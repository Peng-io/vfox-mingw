local removed_paths = {}
local orig_remove = os.remove
os.remove = function(path)
    table.insert(removed_paths, path)
    return true
end

local test = require("vfox.test")

local api_call = 0
local releases_body = [[
[
  {
    "tag_name": "17.0.0-snapshot20261129posix-15.0.0-ucrt-r1",
    "prerelease": true,
    "draft": false,
    "assets": [
      {"name": "winlibs-x86_64-posix-seh-gcc-17.0.0-snapshot20261129-mingw-w64ucrt-15.0.0-r1.zip"}
    ]
  },
  {
    "tag_name": "16.2.0posix-23.1.3-14.0.0-ucrt-r3",
    "prerelease": false,
    "draft": false,
    "assets": [
      {"name": "winlibs-x86_64-posix-seh-gcc-16.2.0-llvm-23.1.3-mingw-w64ucrt-14.0.0-r3.zip"},
      {"name": "winlibs-x86_64-posix-seh-gcc-16.2.0-mingw-w64ucrt-14.0.0-r3.zip"}
    ]
  },
  {
    "tag_name": "16.2.0posix-23.1.3-14.0.0-msvcrt-r3",
    "prerelease": false,
    "draft": false,
    "assets": [
      {"name": "winlibs-x86_64-posix-seh-gcc-16.2.0-mingw-w64msvcrt-14.0.0-r3.zip"}
    ]
  },
  {
    "tag_name": "16.2.0mcf-14.0.0-ucrt-r3",
    "prerelease": false,
    "draft": false,
    "assets": [
      {"name": "winlibs-x86_64-mcf-seh-gcc-16.2.0-mingw-w64ucrt-14.0.0-r3.zip"}
    ]
  },
  {
    "tag_name": "16.0.1-snapshot20260222posix-13.0.0-ucrt-r1",
    "prerelease": false,
    "draft": false,
    "assets": [
      {"name": "winlibs-x86_64-posix-seh-gcc-16.0.1-snapshot20260222-mingw-w64ucrt-13.0.0-r1.zip"}
    ]
  },
  {
    "tag_name": "15.3.0posix-14.0.0-ucrt-r1",
    "prerelease": false,
    "draft": true,
    "assets": [
      {"name": "winlibs-x86_64-posix-seh-gcc-15.3.0-mingw-w64ucrt-14.0.0-r1.zip"}
    ]
  }
]
]]

local plugin = test.load({
    os = "windows",
    arch = "amd64",
    env = {
        VFOX_MINGW_API = "https://mirror.example.com///",
        GITHUB_TOKEN = "secret-token-must-not-leak",
    },
    http = function(req)
        api_call = api_call + 1
        assert(
            req.url == "https://mirror.example.com/repos/brechtsanders/winlibs_mingw/releases?per_page=100",
            "unexpected releases URL: " .. tostring(req.url)
        )
        assert(req.headers["Authorization"] == nil, "GITHUB_TOKEN must never be sent to custom VFOX_MINGW_API mirrors")
        if api_call == 3 then
            return { status_code = 403, body = "rate limit", headers = {} }
        end
        return { status_code = 200, body = releases_body, headers = {} }
    end,
})

local list = plugin:Available({})
assert(#list == 3, "expected 3 compatible non-draft releases, got " .. #list)
assert(
    list[1].version == "16.2.0posix-23.1.3-14.0.0-ucrt-r3",
    "expected latest stable release first, got " .. tostring(list[1].version)
)
assert(list[1].note == "gcc 16.2.0")
assert(list[2].version == "17.0.0-snapshot20261129posix-15.0.0-ucrt-r1")
assert(list[2].note == "gcc 17.0.0 (snapshot)")
assert(list[3].version == "16.0.1-snapshot20260222posix-13.0.0-ucrt-r1")
assert(list[3].note == "gcc 16.0.1 (snapshot)")
assert(#removed_paths == 0, "plain Available must not delete .available.cache")

plugin:Available({ args = { "--no-cache" } })
assert(#removed_paths == 1 and removed_paths[1] == RUNTIME.pluginDirPath .. "/.available.cache")

local ok_rate_limit, err_msg = pcall(function()
    plugin:Available({})
end)
assert(not ok_rate_limit, "expected HTTP 403 to raise error instead of returning empty list")
assert(tostring(err_msg):find("403", 1, true) ~= nil, "expected rate limit hint in error: " .. tostring(err_msg))

os.remove = orig_remove
