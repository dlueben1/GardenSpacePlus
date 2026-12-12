// Runs on the serialization thread. The live tree remains owned by the
// native writer, including all spill units through its normal destructor.
thread_local u32 refBytes{}, windows{};
thread_local bool packaging{}, failed{};
thread_local u32 priorBlock{};
void write(u32 addr,u32 value) { api->write_u32(addr,value); }

// The two retail pointer deserializers reload reader+2c after the tree
// insertion returns. A row contains a resolved address and a pending list.
// Grow at that boundary, before either caller indexes its row.
thread_local u32 table{},tableBytes{},refHigh{};
[[noreturn]] void readerStop(const char* why) {
    log("load_rejected reason=%s",why);
    startup::stop(L"Garden Space+ — Garden Load Stopped",
        L"The garden is damaged, unsupported, or could not be allocated. ReTiP will close without saving this garden. "
        L"Check the ReTiP log and restore a known good backup if necessary. See README.md.",lab);
}
void checkRange(u32 base,u32 size) {
    garden::require(base && size<=INT32_MAX && size<=UINT32_MAX-base,"invalid input range");
}
void validateLoad(u32 h,u32 length) {
    try {
        checkRange(h,length);
        auto bytes=static_cast<const garden::byte*>(api->guest_pointer(h));
        garden::require(bytes,"invalid input");
        garden::validate({bytes,length});
    } catch(const std::exception& e) {readerStop(e.what());}
}
void checkMapping(RexFabricCall* call,u32 result) {
    auto reader=read(0x83a54e08);
    if(!result || !reader || !table || read(reader+0x2c)!=table)
        readerStop("unexpected mapping owner");
    auto index=read(result+12)>>1;
    if(!index || index>read(0x83a54e54)) readerStop("invalid reference index");
    refHigh=std::max(refHigh,index);
    if(index<tableBytes/8) return;
    if(tableBytes>INT32_MAX/2 || index>=tableBytes/4) readerStop("mapping capacity exceeded");
    uint64_t args[]={tableBytes*2,0};
    auto next=lab && environment(L"GSP_FAILURE")==L"reader" ? 0u :
        static_cast<u32>(api->call_guest(call,cleared,args,2));
    if(!next) readerStop("mapping allocation failed");
    memcpy(api->guest_pointer(next),api->guest_pointer(table),tableBytes);
    args[0]=table;
    table=next;
    tableBytes*=2;
    write(reader+0x2c,next);
    api->call_guest(call,0x82223dc0,args,2);
    api->set_gpr(call,3,result);
    log("mapping growth index=%u bytes=%u",index,tableBytes);
}

struct Unit { u32 address,base,capacity; };
thread_local std::vector<Unit> original;
void seal(u32 head) {
    for(u32 p=head;p;p=read(p+4)) {
        u32 cursor=read(p+16), base=read(p+12), capacity=read(p+8);
        if(cursor==base) continue;
        garden::require(cursor-base<=capacity,"cursor outside unit");
        auto it=std::find_if(original.begin(),original.end(),[=](Unit e){return e.address==p;});
        if(it==original.end()) original.push_back({p,base,capacity});
        // Keep both cursor and end unchanged. Only unsealed data contributes
        // to the avatar loop's working set. No pointers to old nodes move.
        write(p+8,capacity-(cursor-base));
        write(p+12,cursor);
    }
}
void checkpoint() {
    auto tree=read(writer+0x2c);
    if(usage(tree+4).bytes<0x40000 && usage(tree+0x24).bytes<0x40000) return;
    seal(tree+4);
    seal(tree+0x24);
    ++windows;
}
void unseal() {
    for(auto e:original) {
        write(e.address+12,e.base);
        write(e.address+8,e.capacity);
    }
    original.clear();
}
garden::Arena arena(u32 p,bool nodes) {
    garden::Arena out;
    for(;p;p=read(p+4)) {
        auto base=read(p+12), len=read(p+16)-base;
        garden::require(len<=read(p+8) && (!nodes || !(len%16)),"bad arena unit");
        out.append(base,len,api->guest_pointer(base));
    }
    return out;
}
void publish(RexFabricCall* call,u32 w,u32 h) {
    auto tree=read(w+0x2c), outer=read(w+0x30);
    garden::require(outer && outer==read(0x82c54cac) && !read(outer+4)
        && h==0x82c54cf0 && read(outer+12)==h-0x30 && !usage(tree+0x44).bytes,"unrecognized output");
    auto nodes=arena(tree+4,true), values=arena(tree+0x24,false);
    auto image=garden::pack(api->guest_pointer(h-0x30),nodes,values);
    garden::validate(std::span<const garden::byte>(image).subspan(0x30));
    garden::require(!lab || environment(L"GSP_FAILURE")!=L"allocation","simulated guest allocation failure");
    const auto size=static_cast<u32>(image.size());
    uint64_t args[]={size,0};
    auto address=static_cast<u32>(api->call_guest(call,cleared,args,2));
    garden::require(address!=0,"guest buffer unavailable");
    memcpy(api->guest_pointer(address),image.data(),size);
    write(outer+8,size);
    write(outer+12,address);
    write(outer+16,address+size);
    write(0x82c54cb0,address);
    write(0x82c54cb4,address+0x148);
    log("packed bytes=%u nodes=%u values=%u windows=%u output=%08X",size,nodes.used,values.used,windows,address);
}
std::array<u32,45> costs{};
uint64_t legacyEstimate() {
    uint64_t result=0;
    for(u32 i=0;i<45;i++) result+=uint64_t(count(i))*costs[i];
    return result;
}
void configure() {
    char old[32]{};
    int len=api->get_cvar("UnlimitedGardenSpace",old,sizeof old);
    log("loader permitted launch oldCvar=%s",len>=0?old:"absent");
    auto classes=read(0x83a612e0);
    if(!expand) return;
    if(classes && read(classes)==INT32_MAX && read(classes+72)==INT32_MAX &&
        read(classes+144)==INT32_MAX && read(0x83a5a8c8)==INT32_MAX && costs[0]) return;
    if(!classes || read(classes)!=40 || read(classes+6*12)!=16 || read(classes+12*12)!=12 || read(0x83a61470)) {
        log("startup_blocked unrecognized or already populated class table");
        startup::stop(L"Garden Space+ — Initialization Failed",
            L"The game capacity table has changed. ReTiP will close to prevent incompatible saves. "
            L"Check the game version and other capacity mods.",lab);
    }
    // 0 is interpreted as full by near-full checks. Use the signed
    // representation ceiling for counts and weight. Keep special checks.
    for(u32 i=0;i<45;i++) {
        auto row=classes+12*i;
        const u32 b=read(row+8);
        costs[i]=read(row+4)+b;
        // A+B is the save estimate. B by itself remains charged against
        // memory on both add and remove. PPC arithmetic wraps at 32 bits.
        write(row+4,0u-b);
    }
    for(auto id:{0,2,4,5,6,7,12,13,14,15,16,17,18,21,24,25,27,28,29,35,36,42})
        write(classes+12*id,INT32_MAX);
    write(0x83a5a8c8,INT32_MAX);
    log("capacity classes=%08X animal=%u tree=%u egg=%u weight_limit=%u",classes,read(classes),
        read(classes+72),read(classes+144),read(0x83a5a8c8));
}