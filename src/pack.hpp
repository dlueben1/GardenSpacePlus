#pragma once
#include <algorithm>
#include <cstdint>
#include <cstring>
#include <stdexcept>
#include <vector>
#include <span>

namespace garden {
using u32=uint32_t;
using byte=unsigned char;
inline void require(bool condition,const char* message) {
    if(!condition) throw std::runtime_error(message);
}
inline u32 get(const byte* p) {
    u32 word;
    memcpy(&word,p,4);
    return _byteswap_ulong(word);
}
inline void put(byte* p,u32 value) {
    value=_byteswap_ulong(value);
    memcpy(p,&value,4);
}

// A stream may return to a previous unit for a small allocation. Copy each
// entire used extent once, in link order, then map pointers by address.
struct Extent { u32 base, size, offset; const byte* bytes; };
struct Arena {
    std::vector<Extent> spans;
    u32 used{};
    void append(u32 base,u32 size,const void* bytes) {
        if(!size) return;
        require(bytes && base && size<=UINT32_MAX-base && size<=INT32_MAX-used,"invalid extent");
        spans.push_back({base,size,used,static_cast<const byte*>(bytes)});
        used+=size;
    }
    void copyTo(byte* dest) {
        std::sort(spans.begin(),spans.end(),[](auto l,auto r){return l.base<r.base;});
        u32 end=0;
        for(auto& e:spans) {
            require(e.base>=end,"overlapping units");
            end=e.base+e.size;
            memcpy(dest+e.offset,e.bytes,e.size);
        }
    }
    u32 relocate(u32 ptr,u32 target,bool node=false) const {
        if(!ptr) return 0;
        auto it=std::upper_bound(spans.begin(),spans.end(),ptr,[](u32 p,auto e){return p<e.base;});
        require(it!=spans.begin(),"pointer below arena");
        auto& e=*--it;
        auto delta=ptr-e.base;
        require(delta<e.size && (!node || !(delta%16)),"invalid stream pointer");
        return target+e.offset+delta;
    }
};

// Input starts with the 0x30 save-game prefix. The existing reader computes
// the actual node base from header + 0x28 + delta, then adds the node capacity.
// Disk bases are relocation tokens, never dereferenced as host/guest pointers.
inline std::vector<byte> pack(const void* prefix,Arena& nodes,Arena& values) {
    const u32 n=nodes.used, v=values.used;
    require(prefix,"null header");
    require(n && !(n%16) && uint64_t(n)+v+0x548<INT32_MAX,"invalid stream size");
    std::vector<byte> out((0x148+n+v+511u)&~511u);
    memcpy(out.data(),prefix,0x148);
    auto h=out.data()+0x30, t=h+0x48, data=h+0x118;
    require(get(h)==0x28 && get(h+4)==1234 && get(h+8)==1 && !get(h+20)
        && get(h+24)==v && get(h+28)==n && !get(h+32) && get(h+0x34)==v,"unexpected native header");
    nodes.copyTo(data);
    values.copyTo(data+n);
    constexpr u32 nb=0x10000000, tree=nb-0xd0;
    const u32 vb=nb+n;
    put(h+0x28,nb); put(h+0x2c,n); put(h+0x30,vb); put(h+0x34,v);
    put(h+0x38,tree); put(h+0x3c,0xf0);
    auto head=[&](u32 offset,u32 base,u32 size){
        auto p=t+offset;
        put(p,0); put(p+4,0); put(p+8,size);
        put(p+12,base); put(p+16,base+size); put(p+20,tree+offset);
    };
    head(4,nb,n); head(0x24,vb,v); head(0x44,0,0);
    put(t+0xb0,nb); put(t+0xb4,n+v);
    // Node and payload arenas must never alias, even across spill chains.
    size_t j=0;
    for(auto e:nodes.spans) {
        require(!(e.size%16),"partial node unit");
        while(j<values.spans.size() && values.spans[j].base+values.spans[j].size<=e.base) ++j;
        require(j==values.spans.size() || values.spans[j].base>=e.base+e.size,"overlapping arenas");
    }
    auto root=nodes.relocate(get(t),nb,true);
    require(root!=0,"missing root");
    put(t,root);
    std::vector<u32> todo{root};
    std::vector<bool> seen(n/16);
    u32 visited=0;
    while(!todo.empty()) {
        auto pos=todo.back()-nb;
        todo.pop_back();
        require(pos<n && !seen[pos/16],"invalid node graph");
        seen[pos/16]=true;
        ++visited;
        auto p=data+pos;
        for(auto field:{p,p+4}) {
            auto q=nodes.relocate(get(field),nb,true);
            if(q) todo.push_back(q);
            put(field,q);
        }
        put(p+12,values.relocate(get(p+12),vb));
    }
    require(visited==n/16,"unreachable nodes");
    return out;
}

// Validate structural invariants before the native recursive rebaser runs.
// This covers the retail binary stream, not every object's internal schema.
inline void validate(std::span<const byte> raw) {
    require(raw.size()>=0x118,"short header");
    auto h=raw.data();
    auto n=get(h+28),v=get(h+24),capacity=get(h+44);
    auto nb=get(h+40),vb=get(h+48);
    require(get(h)==40 && get(h+4)==1234 && get(h+8)==1 && get(h+12)==1 &&
        !get(h+20) && !get(h+32) && get(h+52)==v && get(h+60)==0xf0,"invalid layout");
    require(n && !(n%16) && n<=capacity && 0x118ull+capacity+v<=raw.size() &&
        nb && vb && capacity<=UINT32_MAX-nb && v<=UINT32_MAX-vb &&
        (nb+capacity<=vb || vb+v<=nb),"invalid bounds");
    auto t=h+0x48;
    require(get(t+16)==nb && get(t+20)==nb+n && get(t+48)==vb && get(t+52)==vb+v &&
        get(t+12)==capacity && !get(t+8) && !get(t+40),"invalid tree descriptor");
    struct Next { u32 node,depth; };
    std::vector<Next> work{{get(t),0}};
    std::vector<bool> seen(n/16);
    size_t visited=0;
    while(!work.empty()) {
        auto [ptr,level]=work.back();
        work.pop_back();
        require(level<1024 && ptr>=nb && ptr-nb<n && !((ptr-nb)%16),"invalid node");
        auto offset=ptr-nb;
        require(!seen[offset/16],"repeated node");
        seen[offset/16]=true;
        ++visited;
        auto p=h+0x118+offset;
        if(auto next=get(p+4)) work.push_back({next,level});
        if(auto child=get(p)) work.push_back({child,level+1});
        if(auto payload=get(p+12)) {
            require(payload>=vb && payload-vb<v,"payload outside stream");
            auto kind=get(p+8)>>16;
            if(kind==1 || kind==2 || kind==8 || kind==17)
                require(v-(payload-vb)>=4,"truncated scalar");
        }
    }
    require(visited==n/16,"unreachable data");
}
}
