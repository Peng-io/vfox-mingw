--- 注入 PATH，使 gcc/g++/ld/windres 等可用。
--- @param ctx table 上下文
--- @field ctx.main table 主 SDK 信息（vfox 1.1.1+ 推荐字段）
--- @field ctx.path string SDK 安装目录（旧版兼容回退）
function PLUGIN:EnvKeys(ctx)
    -- winlibs zip 顶层是唯一的 mingw64/ 单目录，vfox 解压会剥掉该层，
    -- 因此 gcc.exe 位于安装根目录下的 bin/。
    local version_path = (ctx.main and ctx.main.path) or ctx.path
    return {
        { key = "PATH", value = version_path .. "/bin" },
    }
end
