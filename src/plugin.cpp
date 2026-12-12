#include <rexfabric/api.h>
#include <windows.h>
#include <bcrypt.h>
#include <array>
#include <atomic>
#include <bit>
#include <cstdarg>
#include <cstdio>
#include <filesystem>
#include <string>
#include "pack.hpp"
#include "backup.hpp"
#include "startup.hpp"

namespace {
using u32 = uint32_t;
namespace fs = std::filesystem;
const RexFabricApi* api;
RexFabricMod* mod;
std::atomic_bool active{};
bool lab{}, expand{}, backupReady{true};
void log(const char* format, ...) noexcept {
    char line[1024] = "GSP ";
    va_list args;
    va_start(args, format);
    vsnprintf(line+4, sizeof(line)-4, format, args);
    va_end(args);
    api->log(mod, REXFABRIC_LOG_INFO, line);
}
bool matches(const fs::path& path, const char* expected) {
    FILE* file{};
    if (_wfopen_s(&file, path.c_str(), L"rb") != 0) return false;
    BCRYPT_HASH_HANDLE hash{};
    bool ok = BCryptCreateHash(BCRYPT_SHA256_ALG_HANDLE, &hash, nullptr, 0, nullptr, 0, 0) == 0;
    std::array<unsigned char,32768> buf;
    while (ok) {
        auto n = fread(buf.data(),1,buf.size(),file);
        if (!n) break;
        ok = BCryptHashData(hash,buf.data(),static_cast<ULONG>(n),0) == 0;
    }
    ok = ok && !ferror(file) && BCryptFinishHash(hash,buf.data(),32,0) == 0;
    fclose(file);
    if (hash) BCryptDestroyHash(hash);
    if (!ok) return false;
    char hex[65]{};
    for (int i=0; i<32; ++i) snprintf(hex+2*i,3,"%02x",buf[i]);
    return strcmp(hex,expected)==0;
}
std::wstring environment(const wchar_t* key) {
    wchar_t buf[4096];
    auto len = GetEnvironmentVariableW(key,buf,4096);
    return len && len<4096 ? std::wstring(buf,len) : std::wstring();
}
fs::path game;
bool verify() {
    wchar_t filename[4096];
    auto n = GetModuleFileNameW(nullptr,filename,4096);
    if (!n || n>=4096) return false;
    game = fs::path(filename).parent_path();
    lab = game==environment(L"GSP_LAB") && game/L"profile"==environment(L"REX_USER_DATA_ROOT")
        && fs::is_regular_file(game/L".gsp-lab");
    expand = !lab || environment(L"GSP_EXPAND")==L"1";
    return matches(filename,"7f9ba911ba83b592f7aaac6ca173c595543162b9dc97c6686374e94472e5741d")
        && matches(game/L"rexruntimerd.dll","bb60cc6b9bf8d74ee8fcaca2317c9fba6173ce60da9df5ce06bb64dd58feed0a")
        && matches(game/L"assets"/L"default.xex","e93e59cb22cc65b6acd0487130cadc91e8158b15c97747915b9167b9322a332a");
}

u32 read(u32 addr) { return api->read_u32(addr); }
u32 reg(RexFabricCall* call, u32 i) { return static_cast<u32>(api->get_gpr(call,i)); }
u32 count(u32 id) { return read(0x83A612E4 + 4*id); }
void budget(const char* event) {
    char counts[510]{};
    size_t used=0;
    for (u32 i=0;i<45;i++)
        used+=snprintf(counts+used,sizeof(counts)-used,"%s%u",i?",":"",count(i));
    log("budget source=%s total=%u weight=%u estimate=%u meter=%.4f reason=%u classes=%s",
        event,read(0x83A61470),read(0x83A5A8B4),read(0x83A5A8B0),api->read_f32(0x83A61624),read(0x83A61610),counts);
}
struct Usage { uint64_t bytes{}; u32 units{}; };
Usage usage(u32 p) {
    Usage s;
    while (p && s.units < 65536) {
        s.bytes+=read(p+16)-read(p+12);
        ++s.units;
        p=read(p+4);
    }
    return s;
}
void stream(const char* event,u32 writer) {
    if (!writer) return;
    u32 tree=read(writer+0x2c);
    if (!tree) return;
    auto nodes=usage(tree+4), values=usage(tree+0x24);
    log("stream phase=%s nodes=%llu values=%llu units=%u,%u refs=%u",event,
        nodes.bytes,values.bytes,nodes.units,values.units,read(tree+0xac));
}

constexpr u32 construct=0x824DBE80, tick=0x824DBFB8, add=0x824DCCA8, removeTag=0x824DCEE8,
    canSave=0x82591B70, saveBegin=0x8227F268, writerCreate=0x82281B70, retrieve=0x8227C360,
    saveEnd=0x8227F948, loadData=0x8227E588, loadBegin=0x8227E6B0, loadEnd=0x8227F0C0,
    saveUnit=0x825442F0, mate=0x8255B0B8, delivery=0x8240BBB8, egg=0x8240BF68,
    hatch=0x82334638, alloc=0x82223CC0, cleared=0x82223D40, alert=0x824CB440;
std::atomic_uint adds{}, removes{}, ticks{}, allocFailures{};
thread_local bool saving{};
thread_local u32 writer{};
constexpr u32 insertRef=0x82209178;
constexpr u32 objectX=0x822819C8, writeFile=0x821C5D40;
#include "stream.inl"
// Compare the reader's actual rebasing with the input image on lab runs.
void audit(u32 h,std::vector<garden::byte>& image) {
    using garden::get;
    auto base=image.data();
    auto nodes=h+0x118, values=nodes+get(base+0x2c);
    auto n=get(base+0x1c), v=get(base+0x18);
    auto nd=nodes-get(base+0x28), vd=values-get(base+0x30);
    auto fix=[](garden::byte* p,u32 delta) {
        auto word=garden::get(p);
        if(word) garden::put(p,word+delta);
    };
    for(u32 i=0;i+16<=n;i+=16) {
        auto p=base+0x118+i;
        fix(p,nd); fix(p+4,nd); fix(p+12,vd);
    }
    log("reader_audit nodes=%u nodeMatch=%d payloadMatch=%d rootMatch=%d",n/16,
        !memcmp(base+0x118,api->guest_pointer(nodes),n),
        !memcmp(base+0x118+get(base+0x2c),api->guest_pointer(values),v),
        get(base+0x48)+nd==read(h+0x48));
}
void observe(RexFabricCall* call,void*) {
    if (!active.load(std::memory_order_acquire)) { api->call_next(call); return; }
    const auto addr=api->call_address(call);
    const auto a=reg(call,3), b=reg(call,4), c=reg(call,5);
    u32 slot=0, before=0;
    std::vector<garden::byte> incoming;
    u32 header=0;
    bool tableAllocation=false;
    switch(addr) {
    case saveBegin:
        saving=expand && a==1; writer=0;
        windows=0; failed=false;
        budget("save"); log("begin mode=%u retained=%u legacyEstimate=%llu",a,read(0x82c54c8c),legacyEstimate());
        break;
    case saveEnd:
        packaging=expand && read(0x82c54bf8)==1;
        priorBlock=read(0x83dbf1a8);
        break;
    case writeFile: log("file_submit addr=%08X size=%u",reg(call,6),reg(call,7)); break;
    case loadBegin: {
        u32 h=read(0x82c54c80);
        u32 retained=read(0x82c54c90);
        if(expand && retained && h==0x82c54cf0 && retained==read(0x82c54cac)) {
            h=read(retained+12)+0x30;
            write(0x82c54c80,h);
            log("retained reader source=%08X",h);
        }
        if(h && !read(0x82c54c88) && read(h+4)==1234 && read(h+28)<=read(0x82c54c84)) {
            refBytes=0x70000;
            refHigh=0;
            if(expand && retained) validateLoad(h,read(0x82c54c84)-0x30);
            if(lab && read(h+0x3c)==0xf0 && read(h+0x1c)<=read(h+0x2c) &&
                0x118ull+read(h+0x2c)+read(h+0x18)<=read(0x82c54c84)) {
                auto p=static_cast<garden::byte*>(api->guest_pointer(h));
                try {
                    incoming.assign(p,p+0x118+read(h+0x2c)+read(h+0x18));
                    header=h;
                } catch(...) { log("reader audit unavailable"); }
            }
        }
        break;
    }
    case cleared:
        if(refBytes && a==0x70000) {
            tableAllocation=true;
            log("ref_allocation bytes=%u",refBytes);
            refBytes=0;
        }
        break;
    case retrieve: stream("final",a); break;
    case loadData:
        log("load_request bytes=%u empty=%u",b,c);
        if(expand && !read(0x82c54c04)) {
            backupReady=c!=0;
            if(!c) {
                try {
                    validateLoad(a,b);
                    snapshots::save(api,a,b);
                    backupReady=true;
                    log("backup original and last-loaded verified");
                } catch(const std::exception& e) {
                    log("backup_failed garden writes suspended reason=%s",e.what());
                }
            }
        }
        break;
    case loadEnd: log("restore nextRef=%u highest=%u tableBytes=%u",read(0x83A54E54),refHigh,tableBytes); break;
    case saveUnit: slot=read(a+0x38); if(slot) before=read(slot); break;
    case alert: if(b==0x100 || b==0x17 || b==0x101) log("event id=%X",b); break;
    }
    api->call_next(call);
    auto result=reg(call,3);
    switch(addr) {
    case construct: configure(); budget("construct"); break;
    case objectX:
        if(saving && !failed && a==writer && a && c==0x8210b4ac) {
            try { checkpoint(); } catch(...) { failed=true; unseal(); log("checkpoint failed"); }
        }
        break;
    case retrieve:
        if(packaging && a==read(0x82c54c6c)) {
            try {
                garden::require(!failed && result,"native writer failed");
                garden::require(backupReady || read(0x82c54c8c),"backup incomplete");
                publish(call,a,b);
            } catch(const std::exception& e) {
                failed=true; write(0x83dbf1a8,1); write(0x82c54c8c,0);
                log("save_rejected reason=%s",e.what());
            }
        }
        break;
    case tick: {
        auto t=++ticks;
        if (t==1 || t%600==0)
            log("tick=%u total=%u animals=%u trees=%u eggs=%u adds=%u removes=%u allocationFailures=%u",
                t,read(0x83A61470),count(0),count(6),count(12),adds.load(),removes.load(),allocFailures.load());
        break;
    }
    case insertRef:
        if(expand && a==0x83a54e0c) checkMapping(call,result);
        break;
    case alloc: case cleared:
        if(tableAllocation && expand) {
            if(!result) readerStop("initial reference allocation failed");
            table=result;
            tableBytes=a;
        }
        if (!result && a && ++allocFailures<=16) log("allocation_failed at=%08X bytes=%u",addr,a);
        break;
    case add: ++adds; break;
    case removeTag: ++removes; break;
    case canSave: {
        static thread_local u32 last=~0u;
        u32 state=(result<<2)|(read(a)<<1)|read(b);
        if (state!=last) log("preflight reason=%u garden=%u profile=%u",result,read(a),read(b));
        last=state;
        break;
    }
    case writerCreate: writer=result; break;
    case saveBegin:
        unseal();
        stream(result?"avatar_pass":"avatar_abort",writer);
        saving=false; writer=0;
        log("save_begin mode=%u accepted=%u",a,result);
        break;
    case saveEnd:
        if(packaging && failed) {
            write(0x83dbf1a8,priorBlock);
            uint64_t args[]={0x17f,0x100,0,0,0,1};
            api->call_guest(call,alert,args,6);
        }
        log("save_end rejected=%u retained=%08X durable=unknown",failed,read(0x82c54c90));
        packaging=false; break;
    case saveUnit:
        if (slot && read(slot)!=before)
            log("unit type=%u state=%u->%u error=%u",read(a),before,read(slot),read(slot+4));
        break;
    case loadBegin:
        refBytes=0;
        log("load_begin reader=%08X",result);
        if(header && result) audit(header,incoming);
        break;
    case loadEnd: table=0; budget("restored"); break;
    case mate:
        if (b) log("pair eligible=%u blocked=%u animals=%u eggs=%u",result,c?read(c):0,count(0),count(12));
        break;
    case delivery: log("delivery sequence=%u tag=%u",result,b); break;
    case egg: {
        auto req=read(a+0x290);
        log("egg_created request=%u actor=%08X",req?read(req+8):0,req?read(req+0x1c):0);
        break;
    }
    case hatch: log("hatch result=%u child=%08X second=%08X reason=%u",result,read(a+0xed4),read(a+0xed8),read(0x83A61610)); break;
    }
}
constexpr u32 hooks[]={construct,tick,add,removeTag,canSave,saveBegin,writerCreate,retrieve,saveEnd,
    loadData,loadBegin,loadEnd,saveUnit,mate,delivery,egg,hatch,alloc,cleared,alert,objectX,writeFile,insertRef};
RexFabricHookId ids[std::size(hooks)]{};
void disarm() {
    active=false;
    for(auto &id:ids) if(id) { api->unhook(id);id=0; }
}
}
extern "C" REXFABRIC_MOD_EXPORT int RexFabricModInit(const RexFabricApi* host,RexFabricMod* self) {
    constexpr auto incompatible=L"Garden Space+ — Unsupported ReTiP build";
    constexpr auto restart=L"Garden Space+ cannot verify this version of ReTiP or RexFabric. "
        L"ReTiP will close before garden selection. Use the supported build listed in README.md. "
        L"Do not open expanded gardens without Garden Space+.";
    if(!host || host->version!=1 || host->size<sizeof(RexFabricApi)) startup::stop(incompatible,restart);
    api=host; mod=self;
    log("init api=%u size=%u",api->version,api->size);
    try {
        if(!verify() || (lab && environment(L"GSP_FAILURE")==L"version")) {
            log("startup_blocked unsupported build");
            startup::stop(incompatible,restart,lab);
        }
        if(startup::enabled(game/L"mods",L"UnlimitedGardenSpace") ||
           startup::enabled(game/L"mods",L"UnlimitedGardenSpacePlus")) {
            log("startup_blocked conflict");
            startup::stop(L"Garden Space+ — Conflicting Mod Detected",
                L"Please disable the original Unlimited Garden Space mod and any earlier Unlimited Garden Space+ build.\n\n"
                L"Open the ReTiP Mods menu, disable those mods, and restart the game. "
                L"If necessary, move GardenSpacePlus out of mods temporarily to access the menu. "
                L"Do not load a garden during that step.\n\nReTiP will now close to protect expanded gardens.",lab);
        }
        auto testHook=lab && environment(L"GSP_FAILURE")==L"hook";
        for(size_t i=0;i<std::size(hooks);++i) {
            if((testHook && i==3) || !api->is_hookable(hooks[i]) ||
                !(ids[i]=api->hook(mod,hooks[i],observe,nullptr))) {
                disarm();log("startup_blocked hook=%08X",hooks[i]);
                startup::stop(L"Garden Space+ — Initialization Failed",
                    L"An essential game hook could not be installed. ReTiP will close to protect your gardens. "
                    L"Check the ReTiP log for the hook address, game version and conflicting mods.",lab);
            }
        }
        active=true;
        log("ready hooks=%zu lab=%d expand=%d",std::size(hooks),lab,expand);
        return 1;
    } catch(...) {
        disarm(); log("startup_blocked configuration or initialization error");
        startup::stop(L"Garden Space+ — Initialization Failed",
            L"ReTiP will close to protect your gardens. Check mods/mods.json, the game files and the ReTiP log.",lab);
    }
}
extern "C" REXFABRIC_MOD_EXPORT void RexFabricModShutdown() { disarm(); }