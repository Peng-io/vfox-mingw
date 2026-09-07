local util = require("util")

--- 返回本插件可安装的版本列表（即含目标 winlibs 变体的 GitHub release）。
--- @param ctx table 空上下文
--- @return table 版本描述列表
function PLUGIN:Available(ctx)
    local releases = util.fetchJson(util.releasesUrl() .. "?per_page=30")
    local list = {}
    for _, r in ipairs(releases) do
        if r.tag_name and util.hasTargetZip(r.assets) then
            -- tag 形如 "16.2.0posix-14.0.0-ucrt-r1"，note 里提炼 gcc 版本方便辨认。
            local gcc = string.match(r.tag_name, "^([%d%.]+)posix%-")
            table.insert(list, {
                version = r.tag_name,
                note = gcc and ("gcc " .. gcc) or "",
            })
        end
    end
    return list
end
