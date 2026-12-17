-- winlibs 用 GitHub Releases 分发，资产名把 架构/线程模型/异常模型/CRT/编译器版本 全编码进去：
--   winlibs-<arch>-<thread>-<exc>-gcc-<gccver>-mingw-w64<crt>-<mwver>-r<rev>.zip
-- 我们固定认 posix 线程 + ucrt CRT：Rust 的 windows-gnu target 需要 posix 线程模型才能可靠用
-- std::thread，ucrt 是 winlibs 现行默认且与 Rust 兼容。其它变体（msvcrt/win32/mcf 等）先不纳入；
-- 架构与异常模型按运行机器自动选（amd64→x86_64/seh，x86→i686/dwarf）。
local UTIL = {}

UTIL.DEFAULT_API_BASE = "https://api.github.com"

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
    if mirror == nil or mirror == "" then
        return UTIL.DEFAULT_API_BASE
    end
    return (mirror:gsub("/+$", ""))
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

local function getGithubToken()
    local token = os.getenv("GITHUB_TOKEN")
    if token ~= nil and token ~= "" then
        return token
    end
    token = os.getenv("GH_TOKEN")
    if token ~= nil and token ~= "" then
        return token
    end
    return nil
end

local function isOfficialGithubApiUrl(url)
    return url == UTIL.DEFAULT_API_BASE or url:sub(1, #UTIL.DEFAULT_API_BASE + 1) == UTIL.DEFAULT_API_BASE .. "/"
end

local function githubHeaders(url)
    local headers = {
        ["Accept"] = "application/vnd.github+json",
    }
    -- 仅向官方 api.github.com 携带令牌，避免泄漏给自定义 VFOX_MINGW_API 镜像
    if isOfficialGithubApiUrl(url) then
        local token = getGithubToken()
        if token ~= nil then
            headers["Authorization"] = "Bearer " .. token
        end
    end
    return headers
end

function UTIL.fetchJson(url)
    local http = require("http")
    local json = require("json")
    local resp, err = http.get({
        url = url,
        headers = githubHeaders(url),
    })
    if err ~= nil or resp == nil then
        return nil, "请求 GitHub Releases 失败: " .. tostring(err or "空响应")
    end
    if resp.status_code ~= 200 then
        if resp.status_code == 403 or resp.status_code == 429 then
            return nil,
                "请求 GitHub Releases 受限 (HTTP "
                    .. tostring(resp.status_code)
                    .. ")，可配置 GITHUB_TOKEN 或 VFOX_MINGW_API"
        end
        return nil, "请求 GitHub Releases 失败: HTTP " .. tostring(resp.status_code)
    end
    local ok, decoded = pcall(json.decode, resp.body)
    if not ok or type(decoded) ~= "table" then
        return nil, "解析 GitHub Releases 响应失败"
    end
    return decoded, nil
end

function UTIL.fetchReleases()
    return UTIL.fetchJson(UTIL.releasesUrl() .. "?per_page=100")
end

-- 资产名是否匹配目标变体（<arch>/posix/<exc>/ucrt/zip）。
-- 默认优先排除 -llvm- 大包；仅在允许回退时匹配带 LLVM 的资产。
function UTIL.isTargetAsset(name, arch, exc, allowLlvm)
    if type(name) ~= "string" then
        return false
    end
    local matched = string.match(name, "^winlibs%-" .. arch .. "%-posix%-" .. exc .. "%-gcc%-") ~= nil
        and string.match(name, "%-mingw%-w64ucrt%-") ~= nil
        and string.match(name, "%.zip$") ~= nil
    if not matched then
        return false
    end
    if not allowLlvm and string.match(name, "%-llvm%-") ~= nil then
        return false
    end
    return true
end

-- 从 release 的 assets 里优先挑出纯 GCC zip，找不到时再回退带 -llvm- 的 zip。
function UTIL.findZipAsset(assets, arch, exc)
    arch = arch or UTIL.arch()
    exc = exc or UTIL.exc(arch)
    for _, allowLlvm in ipairs({ false, true }) do
        for _, a in ipairs(assets or {}) do
            if UTIL.isTargetAsset(a.name, arch, exc, allowLlvm) then
                return a
            end
        end
    end
    return nil
end

-- 该 release 的 assets 里是否含目标 zip 资产。
function UTIL.hasTargetZip(assets, arch, exc)
    return UTIL.findZipAsset(assets, arch, exc) ~= nil
end

function UTIL.isSnapshotRelease(release)
    if type(release) ~= "table" then
        return false
    end
    if release.prerelease == true then
        return true
    end
    return string.find(tostring(release.tag_name or ""), "snapshot", 1, true) ~= nil
end

function UTIL.extractGccNote(tagName, isSnapshot)
    if type(tagName) ~= "string" then
        return ""
    end
    local gcc = string.match(tagName, "^([%d%.]+)posix%-") or string.match(tagName, "^([%d%.]+)%-snapshot.-posix%-")
    if gcc ~= nil then
        if isSnapshot then
            return "gcc " .. gcc .. " (snapshot)"
        end
        return "gcc " .. gcc
    end
    return isSnapshot and "snapshot" or ""
end

-- 拉取 winlibs 随资产发布的独立 .sha256 校验文件，校验并返回 64 位小写十六进制摘要。
function UTIL.fetchSha256(url)
    local http = require("http")
    local resp, err = http.get({ url = url })
    if err ~= nil or resp == nil or resp.status_code ~= 200 then
        return nil,
            "无法获取校验文件: " .. url .. " (" .. tostring(
                err or ("HTTP " .. tostring(resp and resp.status_code or "unknown"))
            ) .. ")"
    end
    -- 文件形如 "<64位hex>  <文件名>"，要求前导连续十六进制串恰好 64 位。
    local hex = string.match(resp.body or "", "^%s*(%x+)")
    if hex == nil or #hex ~= 64 then
        return nil, "校验文件格式无效: " .. url
    end
    return string.lower(hex), nil
end

-- 是否为纯 x.y.z 形式（用户输入可能是 gcc 版本简写而非完整 tag）。
function UTIL.isPlainGccVer(s)
    return type(s) == "string" and string.match(s, "^%d+%.%d+%.%d+$") ~= nil
end

function UTIL.escapePattern(s)
    return (s:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
end

return UTIL
