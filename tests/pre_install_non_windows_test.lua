local test = require("vfox.test")

local plugin = test.load({
    os = "linux",
    arch = "amd64",
    http = function()
        error("PreInstall must reject non-Windows before querying releases")
    end,
})

local ok, err = pcall(function()
    plugin:PreInstall({ version = "latest" })
end)
assert(not ok, "expected PreInstall to reject non-Windows OS")
assert(tostring(err):find("Windows", 1, true) ~= nil, "unexpected error message: " .. tostring(err))
