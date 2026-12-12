#pragma once
#include <roapi.h>
#include <winrt/Windows.Foundation.Collections.h>
#include <winrt/Windows.Data.Json.h>
#include <fstream>

namespace startup {
namespace fs=std::filesystem;
// Match the loader's ASCII folder comparison. A saved CVar is not evidence
// of loaded scripts, and scripts can initialize after native plugins.
inline bool enabled(const fs::path& mods,const wchar_t* folder) {
    if(!fs::exists(mods/folder)) return false;
    auto config=mods/L"mods.json";
    if(!fs::exists(config)) return true;
    std::ifstream file(config,std::ios::binary);
    std::string json(std::istreambuf_iterator<char>{file},{});
    if(file.bad() || json.empty()) throw std::runtime_error("unreadable mod list");
    if(json.starts_with("\xef\xbb\xbf")) json.erase(0,3);
    struct Apartment {
        HRESULT hr=RoInitialize(RO_INIT_MULTITHREADED);
        ~Apartment(){ if(SUCCEEDED(hr)) RoUninitialize(); }
    } apartment;
    if(FAILED(apartment.hr) && apartment.hr!=RPC_E_CHANGED_MODE)
        throw std::runtime_error("json initialization");
    auto object=winrt::Windows::Data::Json::JsonObject::Parse(winrt::to_hstring(json));
    if(!object.HasKey(L"disabled")) return true;
    for(auto item:object.GetNamedArray(L"disabled")) {
        auto name=item.GetString();
        if(CompareStringOrdinal(name.c_str(),static_cast<int>(name.size()),folder,-1,TRUE)==CSTR_EQUAL)
            return false;
    }
    return true;
}

[[noreturn]] inline void stop(const wchar_t* title,const wchar_t* explanation,bool silent=false) noexcept {
    if(!silent) MessageBoxW(nullptr,explanation,title,MB_OK|MB_ICONERROR|MB_SETFOREGROUND|MB_TASKMODAL);
    // Returning false unloads only this DLL. The unmodified reader could
    // subsequently try to load a garden with more than 57,343 mappings.
    ExitProcess(ERROR_CANCELLED);
}
}