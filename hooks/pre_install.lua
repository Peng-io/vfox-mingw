local util = require("util")

--- 根据用户输入版本定位含兼容 ucrt 资产的 release，返回下载信息（含强制 sha256 校验）。
--- @param ctx table 上下文
--- @field ctx.version string 用户输入版本
--- @return table 安装信息 { version, url, sha256 }
function PLUGIN:PreInstall(ctx)
    if string.lower(RUNTIME.osType or "") ~= "windows" then
        error("mingw64 仅支持 Windows 平台，当前系统: " .. tostring(RUNTIME.osType))
    end

    local input = ctx and ctx.version
    if input == nil or input == "" then
        error("version not found for provided version null")
    end

    local arch = util.arch()
    local releases, err = util.fetchReleases()
    if releases == nil then
        error(err)
    end

    local target = nil
    local targetZip = nil
    local fallbackTarget = nil
    local fallbackZip = nil
    local exactMatchedTag = false

    local plainPatternStable = nil
    local plainPatternSnap = nil
    if util.isPlainGccVer(input) then
        local escaped = util.escapePattern(input)
        plainPatternStable = "^" .. escaped .. "posix%-"
        plainPatternSnap = "^" .. escaped .. "%-snapshot.-posix%-"
    end

    for _, r in ipairs(releases) do
        if type(r) == "table" and not r.draft and r.tag_name then
            local zip = util.findZipAsset(r.assets, arch)
            if input == r.tag_name then
                exactMatchedTag = true
                if zip ~= nil then
                    target = r
                    targetZip = zip
                    break
                end
            elseif zip ~= nil then
                local snapshot = util.isSnapshotRelease(r)
                if input == "latest" then
                    if not snapshot then
                        target = r
                        targetZip = zip
                        break
                    elseif fallbackTarget == nil then
                        fallbackTarget = r
                        fallbackZip = zip
                    end
                elseif plainPatternStable ~= nil then
                    if string.match(r.tag_name, plainPatternStable) ~= nil and not snapshot then
                        target = r
                        targetZip = zip
                        break
                    elseif
                        fallbackTarget == nil
                        and (
                            string.match(r.tag_name, plainPatternStable) ~= nil
                            or string.match(r.tag_name, plainPatternSnap) ~= nil
                        )
                    then
                        fallbackTarget = r
                        fallbackZip = zip
                    end
                end
            end
        end
    end

    if target == nil then
        target = fallbackTarget
        targetZip = fallbackZip
    end

    if target == nil then
        if exactMatchedTag then
            error("no compatible winlibs asset for arch " .. arch .. " in " .. input)
        end
        error("version not found for provided version " .. tostring(input))
    end

    -- winlibs 每个 zip 都带同名 .sha256 文件，缺失或格式无效时拒绝安装
    local sha256, shaErr = util.fetchSha256(targetZip.browser_download_url .. ".sha256")
    if sha256 == nil then
        error(shaErr)
    end

    return {
        version = target.tag_name,
        url = targetZip.browser_download_url,
        sha256 = sha256,
    }
end
