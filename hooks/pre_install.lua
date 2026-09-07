local util = require("util")

--- 根据用户输入版本定位对应 release，挑出目标 zip 资产并返回下载信息（含 sha256 校验）。
--- @param ctx table 上下文
--- @field ctx.version string 用户输入版本
--- @return table 安装信息 { version, url, sha256 }
function PLUGIN:PreInstall(ctx)
    local input = ctx.version
    local arch = util.arch()

    local releases = util.fetchJson(util.releasesUrl() .. "?per_page=30")
    local target = nil
    for _, r in ipairs(releases) do
        if r.tag_name then
            local matched = input == "latest"
                or input == r.tag_name
                -- 支持 "16.2.0" 这类 gcc 版本简写：匹配同前缀 tag。
                or (util.isPlainGccVer(input) and string.match(r.tag_name, "^" .. input .. "posix%-"))
            if matched then
                target = r
                break
            end
        end
    end

    if target == nil then
        error("version not found for provided version " .. (input or "null"))
    end

    local zip = util.findZipAsset(target.assets, arch)
    if zip == nil then
        error("no compatible winlibs asset for arch " .. arch .. " in " .. target.tag_name)
    end

    -- winlibs 每个 zip 都带同名 .sha256 文件，用它做完整性校验最可靠。
    local sha256 = util.fetchSha256(zip.browser_download_url .. ".sha256")
    return {
        version = target.tag_name,
        url = zip.browser_download_url,
        sha256 = sha256,
    }
end
