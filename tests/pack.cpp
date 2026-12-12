#include <string>
#include <array>
#include <iostream>
#include "pack.hpp"

using namespace garden;
namespace {
int checks;
void expect(bool pass) {
    if(!pass) throw std::logic_error("failed check " + std::to_string(checks+1));
    ++checks;
}
template<typename Action> void bad(Action action) {
    try { action(); }
    catch(const std::runtime_error&) { ++checks; return; }
    expect(false);
}
struct Sample {
    byte prefix[0x148]{},first[32]{},second[16]{},left[4]{1,2,3,4},right[4]{5,6,7,8};
    Arena nodes,values;
    Sample() {
        auto h=prefix+0x30;
        put(h,40); put(h+4,1234); put(h+8,1); put(h+12,1);
        put(h+24,8); put(h+28,48); put(h+52,8); put(h+72,0x9010);
        nodes.append(0x9000,32,first);
        nodes.append(0x5000,16,second);
        values.append(0xb000,4,left);
        values.append(0xa000,4,right);
        put(first+16,0x5000);
        put(second+4,0x9000);
        put(first+12,0xa000); put(second+12,0xb000);
        put(first+8,1<<16);
    }
    auto image(){ return pack(prefix,nodes,values); }
};
}
int main() try {
    Sample s;
    auto packed=s.image();
    auto bytes=std::span<byte>(packed).subspan(48);
    validate(bytes);
    auto h=bytes.data(),p=h+0x118;
    auto n=get(h+40),v=get(h+48);
    expect(packed.size()==512 && v==n+48 && get(h+72)==n+16);
    expect(get(p+16)==n+32 && get(p+36)==n);
    expect(get(p+12)==v+4 && get(p+44)==v);
    expect(get(p+48)==0x01020304 && get(p+52)==0x05060708);
    expect(get(s.first+16)==0x5000 && get(s.second+4)==0x9000);
    auto corrupt=[&](byte* field,u32 val) {
        auto prior=get(field);
        put(field,val); bad([&]{validate(bytes);}); put(field,prior);
    };
    corrupt(h+4,0); corrupt(h+8,2); corrupt(h+24,4); corrupt(h+28,47);
    corrupt(h+44,UINT32_MAX); corrupt(h+48,n); corrupt(h+60,0);
    corrupt(h+72,0); corrupt(h+72,n+1); corrupt(h+72,n+48);
    corrupt(h+72+20,n+32); corrupt(p+12,v+6); corrupt(p+12,v+8);
    corrupt(p+16,n+16); corrupt(p+16,0); corrupt(p+4,n+32);
    bad([&]{validate(bytes.first(0x117));});
    bad([&]{validate(bytes.first(0x118+55));});
    for(auto ptr:{0u,1u,0x9001u,0x9020u,0x9010u,0x9000u}) {
        Sample a; put(a.first+16,ptr); bad([&]{a.image();});
    }
    put(s.second+12,0xa004); bad([&]{s.image();});
    Sample a; a.nodes.spans[1].base=0x9010; bad([&]{a.image();});
    Sample b; b.values.spans[0].base=0x5008; bad([&]{b.image();});
    Sample c; put(c.prefix+48+24,9); bad([&]{c.image();});
    bad([&]{pack(nullptr,c.nodes,c.values);});
    Arena huge;
    bad([&]{huge.append(UINT32_MAX-1,2,h);});
    bad([&]{huge.append(1,1,nullptr);});
    huge.append(1,INT32_MAX,h);
    bad([&]{huge.append(1,1,h);});
    bad([&]{pack(h,c.nodes,huge);});
    std::cout << checks << " packer checks passed\n";
    return 0;
} catch(const std::exception& e) {
    std::cerr << e.what() << "\n";
    return 1;
}
