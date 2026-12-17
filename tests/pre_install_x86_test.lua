local test = require("vfox.test")

local sha_i686 = "cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"

local plugin = test.load({
    os = "windows",
    arch = "386",
    http = function(req)
        if req.url == "https://api.github.com/repos/brechtsanders/winlibs_mingw/releases?per_page=100" then
            return {
                status_code = 200,
                body = [[
[
  {
    "tag_name": "16.2.0posix-23.1.3-14.0.0-ucrt-r3",
    "prerelease": false,
    "draft": false,
    "assets": [
      {
        "name": "winlibs-i686-posix-dwarf-gcc-16.2.0-mingw-w64ucrt-14.0.0-r3.zip",
        "browser_download_url": "https://dl.example.com/i686.zip"
      },
      {
        "name": "winlibs-x86_64-posix-seh-gcc-16.2.0-mingw-w64ucrt-14.0.0-r3.zip",
        "browser_download_url": "https://dl.example.com/x64.zip"
      }
    ]
  }
]
]],
                headers = {},
            }
        end
        if req.url == "https://dl.example.com/i686.zip.sha256" then
            return { status_code = 200, body = sha_i686 .. "  i686.zip\n", headers = {} }
        end
        return { status_code = 404, body = "", headers = {} }
    end,
})

local res = plugin:PreInstall({ version = "latest" })
assert(res.url == "https://dl.example.com/i686.zip", "expected i686/dwarf asset, got " .. tostring(res.url))
assert(res.sha256 == sha_i686)
