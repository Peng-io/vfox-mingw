local util = require("util")

local function hasNoCacheFlag(ctx)
    if type(ctx) ~= "table" or type(ctx.args) ~= "table" then
        return false
    end
    for _, arg in ipairs(ctx.args) do
        if arg == "--no-cache" then
            return true
        end
    end
    return false
end

--- 返回本插件可安装的版本列表（含目标 winlibs ucrt 变体的 GitHub release）。
--- 正式版排在 snapshot 之前，保证 `vfox install mingw64@latest` 选中最新稳定版。
--- @param ctx table 上下文（含 args）
--- @return table 版本描述列表
function PLUGIN:Available(ctx)
    if hasNoCacheFlag(ctx) and RUNTIME ~= nil and RUNTIME.pluginDirPath ~= nil and RUNTIME.pluginDirPath ~= "" then
        pcall(os.remove, RUNTIME.pluginDirPath .. "/.available.cache")
    end

    local releases, err = util.fetchReleases()
    if releases == nil then
        error(err)
    end

    local stable = {}
    local snapshots = {}
    for _, r in ipairs(releases) do
        if type(r) == "table" and not r.draft and r.tag_name and util.hasTargetZip(r.assets) then
            local snapshot = util.isSnapshotRelease(r)
            local item = {
                version = r.tag_name,
                note = util.extractGccNote(r.tag_name, snapshot),
            }
            if snapshot then
                snapshots[#snapshots + 1] = item
            else
                stable[#stable + 1] = item
            end
        end
    end

    for _, item in ipairs(snapshots) do
        stable[#stable + 1] = item
    end
    return stable
end
