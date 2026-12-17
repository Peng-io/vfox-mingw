--- !!! DO NOT EDIT OR RENAME !!!
PLUGIN = {}

--- !!! MUST BE SET !!!
--- 插件名（同时充当 SDK 名，供 vfox install/use/.vfox.toml 引用）
PLUGIN.name = "mingw64"
--- 插件版本
PLUGIN.version = "0.1.0"
--- 上游 SDK 出处（winlibs 官方仓库）
PLUGIN.homepage = "https://github.com/brechtsanders/winlibs_mingw"
--- 插件许可证
PLUGIN.license = "Apache 2.0"
--- 插件描述
PLUGIN.description =
    "MinGW-w64 (winlibs) 工具链，向 Rust 的 x86_64-pc-windows-gnu 提供 gcc/g++ 作为 linker。"

--- !!! OPTIONAL !!!
--- 最低兼容的 vfox 版本
PLUGIN.minRuntimeVersion = "0.3.0"
--- 插件更新清单（供 vfox update 在无法访问官方注册表或 --source 安装时回退更新）
PLUGIN.manifestUrl = "https://github.com/Peng-io/vfox-mingw/releases/download/manifest/manifest.json"
PLUGIN.notes = {}

--- 不解析其它版本遗留文件（本插件没有 .nvmrc 这类版本源），留空
PLUGIN.legacyFilenames = {}
