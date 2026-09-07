-- winlibs 用 GitHub Releases 分发，资产名把 架构/线程模型/异常模型/CRT/编译器版本 全编码进去：
--   winlibs-<arch>-<thread>-<exc>-gcc-<gccver>-mingw-w64<crt>-<mwver>-r<rev>.zip
-- 我们固定认 posix 线程 + ucrt CRT：Rust 的 windows-gnu target 需要 posix 线程模型才能可靠用
-- std::thread，ucrt 是 winlibs 现行默认且与 Rust 兼容。其它变体（msvcrt/win32 等）先不纳入，
-- 确有需要再扩展匹配 pattern。架构与异常模型按运行机器自动选（amd64→x86_64/seh，x86→i686/dwarf）。
local UTIL = {}

-- RUNTIME.archType 由 vfox 注入（amd64/arm64/...），此处映射到 winlibs 的架构段。
local ARCH_MAP = {
    amd64 = "x86_64",
    x86_64 = "x86_64",
    x64 = "x86_64",
    ["386"] = "i686",
    i686 = "i686",
    x86 = "i686",
    arm64 = "aarch64",
    aarch64 = "aarch64",
}

-- Windows 上各架构对应的异常模型：x64 是 SEH，x86 是 dwarf。
local EXC_MAP = {
    x86_64 = "seh",
    i686 = "dwarf",
    aarch64 = "seh",
}

function UTIL.apiBaseUrl()
    local mirror = os.getenv("VFOX_MINGW_API")
    if mirror == "" or mirror == nil then
        return "https://api.github.com"
    end
    return mirror
end

function UTIL.releasesUrl()
    return UTIL.apiBaseUrl() .. "/repos/brechtsanders/winlibs_mingw/releases"
end

-- 按运行架构确定 arch；未知时回退 x86_64（当前 Windows 用户绝对主流）。
function UTIL.arch()
    return ARCH_MAP[RUNTIME.archType] or "x86_64"
end

function UTIL.exc(arch)
    arch = arch or UTIL.arch()
    return EXC_MAP[arch] or "seh"
end

local function fetchJson(url)
    local http = require("http")
    local json = require("json")
    local resp, err = http.get({ url = url })
    if err ~= nil or resp.status_code ~= 200 then
        return {}
    end
    local ok, decoded = pcall(json.decode, resp.body)
    if not ok then
        return {}
    end
    return decoded
end
UTIL.fetchJson = fetchJson

-- 资产名是否匹配目标变体（<arch>/posix/<exc>/ucrt/zip）。
function UTIL.isTargetAsset(name, arch, exc)
    if name == nil then
        return false
    end
    return string.match(name, "^winlibs%-" .. arch .. "%-posix%-" .. exc .. "%-gcc%-") ~= nil
        and string.match(name, "%-mingw%-w64ucrt%-") ~= nil
        and string.match(name, "%.zip$") ~= nil
end

-- 该 release 的 assets 里是否含目标 zip 资产。
function UTIL.hasTargetZip(assets, arch, exc)
    arch = arch or UTIL.arch()
    exc = exc or UTIL.exc(arch)
    for _, a in ipairs(assets or {}) do
        if UTIL.isTargetAsset(a.name, arch, exc) then
            return true
        end
    end
    return false
end

-- 从 release 的 assets 里挑出目标 zip 资产。
function UTIL.findZipAsset(assets, arch, exc)
    arch = arch or UTIL.arch()
    exc = exc or UTIL.exc(arch)
    for _, a in ipairs(assets or {}) do
        if UTIL.isTargetAsset(a.name, arch, exc) then
            return a
        end
    end
    return nil
end

-- 拉取 winlibs 随资产发布的独立 .sha256 校验文件，返回 64 位十六进制摘要。
function UTIL.fetchSha256(url)
    local http = require("http")
    local resp, err = http.get({ url = url })
    if err ~= nil or resp.status_code ~= 200 then
        return ""
    end
    -- 文件形如 "<64位hex>  <文件名>"，%x+ 匹配第一个连续十六进制串即摘要。
    local hex = string.match(resp.body, "(%x+)")
    if hex then
        return string.sub(hex, 1, 64)
    end
    return ""
end

-- 是否为纯 x.y.z 形式（用户输入可能是 gcc 版本简写而非完整 tag）。
function UTIL.isPlainGccVer(s)
    return s ~= nil and string.match(s, "^%d+%.%d+%.%d+$") ~= nil
end

return UTIL
