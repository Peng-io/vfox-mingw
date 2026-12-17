local test = require("vfox.test")

local plugin = test.load({
    os = "windows",
    arch = "amd64",
})

local envs = plugin:EnvKeys({
    main = { name = "mingw64", version = "16.2.0posix-23.1.3-14.0.0-ucrt-r3", path = "C:\\vfox\\main" },
    path = "C:\\vfox\\legacy_ignored",
})
assert(#envs == 1 and envs[1].key == "PATH" and envs[1].value == "C:\\vfox\\main/bin")

local legacy = plugin:EnvKeys({
    path = "C:\\vfox\\legacy",
})
assert(#legacy == 1 and legacy[1].key == "PATH" and legacy[1].value == "C:\\vfox\\legacy/bin")
