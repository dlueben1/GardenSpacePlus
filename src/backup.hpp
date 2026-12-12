#pragma once
#include <shlobj.h>
#include <fstream>

namespace snapshots {
namespace fs=std::filesystem;

// The runtime is the only writer to the live packages. Create a separate,
// recoverable copy before conversion and refresh the last loaded copy on
// each subsequent import. Never copy account files or another mod's state.
inline fs::path root(const RexFabricApi* api) {
    char buf[4096]{};
    int len=api->get_cvar("user_data_root",buf,sizeof buf);
    if(len>=static_cast<int>(sizeof buf)) throw std::runtime_error("root too long");
    if(len>0) return fs::absolute(fs::path(std::u8string(reinterpret_cast<const char8_t*>(buf),len)));
    PWSTR path=nullptr;
    if(FAILED(SHGetKnownFolderPath(FOLDERID_Documents,0,nullptr,&path)))
        throw std::runtime_error("no Documents path");
    fs::path docs(path);
    CoTaskMemFree(path);
    return docs/L"retip";
}
inline void plain(const fs::path& path) {
    DWORD attr=GetFileAttributesW(path.c_str());
    garden::require(attr!=INVALID_FILE_ATTRIBUTES && !(attr&FILE_ATTRIBUTE_REPARSE_POINT),
                    "missing or linked backup path");
}
inline void preserve(const fs::path& from,const fs::path& to,bool replace) {
    plain(from);
    if(fs::exists(to)) {
        plain(to);
        if(!replace) return;
    }
    auto tmp=to;
    tmp+=L".partial-"+std::to_wstring(GetCurrentProcessId())+L"-"+std::to_wstring(GetTickCount64());
    garden::require(CopyFileW(from.c_str(),tmp.c_str(),TRUE)!=0,"copy failed");
    garden::require(fs::file_size(from)==fs::file_size(tmp),"short backup");
    garden::require(MoveFileExW(tmp.c_str(),to.c_str(),MOVEFILE_WRITE_THROUGH |
        (replace?MOVEFILE_REPLACE_EXISTING:0))!=0,"backup rename failed");
}
inline void save(const RexFabricApi* api,uint32_t source,uint32_t length) {
    const auto base=root(api);
    const auto title=base/L"B13EBABEBABEBABE"/L"4D53085F";
    const auto packages=title/L"00000001";
    std::string name;
    for(unsigned i=0;i<42;i++) {
        auto c=api->read_u8(0x83DBEF74+i);
        if(!c) break;
        garden::require(isalnum(c) || c=='_', "invalid slot name");
        name.push_back(static_cast<char>(c));
    }
    garden::require(name.starts_with("pinsav") && name.size()<42,"missing garden selection");
    const auto file=packages/name/L"save.txt";
    std::ifstream in(file,std::ios::binary);
    in.seekg(0x230);
    char buf[32768];
    auto ptr=static_cast<const char*>(api->guest_pointer(source));
    for(size_t n=0;n<length;) {
        size_t amount=std::min<size_t>(sizeof buf,length-n);
        garden::require(in.read(buf,amount) && !memcmp(ptr+n,buf,amount),"selected slot does not match import");
        n+=amount;
    }
    in.close();
    auto dir=base/L"GardenSpacePlus";
    fs::create_directory(dir);
    plain(dir);
    for(bool rolling:{false,true}) {
        auto dest=dir/(rolling?L"last-loaded":L"original");
        fs::create_directory(dest);
        plain(dest);
        // Keep the shared profile from the same import as each garden.
        // Leave older flat backups untouched for manual recovery.
        dest/=L"by-slot";
        fs::create_directory(dest);
        plain(dest);
        dest/=name;
        fs::create_directory(dest);
        plain(dest);
        for(const auto& slot:{std::string("pinpro"),name}) {
            const auto path=dest/slot;
            fs::create_directory(path);
            plain(path);
            const auto header=slot+".header";
            const auto thumb=packages/slot/L"__thumbnail.png";
            if(fs::exists(thumb)) preserve(thumb,path/thumb.filename(),rolling);
            preserve(title/L"Headers"/L"00000001"/header,dest/header,rolling);
            auto filename=slot==name?"save.txt":"profile.txt";
            preserve(packages/slot/filename,path/filename,rolling);
        }
    }
}
}