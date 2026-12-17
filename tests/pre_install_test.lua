local test = require("vfox.test")

local sha_16 = "1f04e482797dc5f71fe2875cf2b743bfb9f5fd1de0955fdd3118438c0432ba5f"
local sha_14 = "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
local sha_snap = "2e412a01dc3a4a52d0d41948330ff8d4ca9c9efcdb212edf5020c9cf8ae60597"
local sha_llvm = "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"

local releases_body = [[
[
  {
    "tag_name": "17.0.0-snapshot20261129posix-15.0.0-ucrt-r1",
    "prerelease": true,
    "draft": false,
    "assets": [
      {
        "name": "winlibs-x86_64-posix-seh-gcc-17.0.0-snapshot20261129-mingw-w64ucrt-15.0.0-r1.zip",
        "browser_download_url": "https://dl.example.com/17-snap.zip"
      }
    ]
  },
  {
    "tag_name": "16.3.0posix-23.1.3-14.0.0-ucrt-r1",
    "prerelease": false,
    "draft": false,
    "assets": [
      {
        "name": "winlibs-x86_64-posix-seh-gcc-16.3.0-llvm-23.1.3-mingw-w64ucrt-14.0.0-r1.zip",
        "browser_download_url": "https://dl.example.com/16.3-llvm.zip"
      }
    ]
  },
  {
    "tag_name": "16.2.0posix-23.1.3-14.0.0-ucrt-r3",
    "prerelease": false,
    "draft": false,
    "assets": [
      {
        "name": "winlibs-x86_64-posix-seh-gcc-16.2.0-llvm-23.1.3-mingw-w64ucrt-14.0.0-r3.zip",
        "browser_download_url": "https://dl.example.com/16.2-llvm.zip"
      },
      {
        "name": "winlibs-x86_64-posix-seh-gcc-16.2.0-mingw-w64ucrt-14.0.0-r3.zip",
        "browser_download_url": "https://dl.example.com/16.2-gcc.zip"
      }
    ]
  },
  {
    "tag_name": "14.2.0posix-19.1.7-12.0.0-msvcrt-r3",
    "prerelease": false,
    "draft": false,
    "assets": [
      {
        "name": "winlibs-x86_64-posix-seh-gcc-14.2.0-mingw-w64msvcrt-12.0.0-r3.zip",
        "browser_download_url": "https://dl.example.com/14.2-msvcrt.zip"
      }
    ]
  },
  {
    "tag_name": "14.2.0posix-19.1.1-12.0.0-ucrt-r2",
    "prerelease": false,
    "draft": false,
    "assets": [
      {
        "name": "winlibs-x86_64-posix-seh-gcc-14.2.0-mingw-w64ucrt-12.0.0-r2.zip",
        "browser_download_url": "https://dl.example.com/14.2-ucrt.zip"
      }
    ]
  },
  {
    "tag_name": "14.1.0posix-12.0.0-ucrt-r1",
    "prerelease": false,
    "draft": false,
    "assets": [
      {
        "name": "winlibs-x86_64-posix-seh-gcc-14.1.0-mingw-w64ucrt-12.0.0-r1.zip",
        "browser_download_url": "https://dl.example.com/14.1-no-sha.zip"
      }
    ]
  }
]
]]

local plugin = test.load({
    os = "windows",
    arch = "amd64",
    env = {
        GITHUB_TOKEN = "gh-test-token",
    },
    http = function(req)
        if req.url == "https://api.github.com/repos/brechtsanders/winlibs_mingw/releases?per_page=100" then
            assert(req.headers["Authorization"] == "Bearer gh-test-token")
            return { status_code = 200, body = releases_body, headers = {} }
        end
        if req.url == "https://dl.example.com/16.3-llvm.zip.sha256" then
            return { status_code = 200, body = sha_llvm .. "  file.zip\n", headers = {} }
        end
        if req.url == "https://dl.example.com/16.2-gcc.zip.sha256" then
            return { status_code = 200, body = string.upper(sha_16) .. "  file.zip\n", headers = {} }
        end
        if req.url == "https://dl.example.com/14.2-ucrt.zip.sha256" then
            return { status_code = 200, body = sha_14 .. "  file.zip\n", headers = {} }
        end
        if req.url == "https://dl.example.com/17-snap.zip.sha256" then
            return { status_code = 200, body = sha_snap .. "  file.zip\n", headers = {} }
        end
        return { status_code = 404, body = "", headers = {} }
    end,
})

-- 1. latest selects newest non-snapshot release (16.3.0 in this fixture, falling back to -llvm- when needed)
local latest = plugin:PreInstall({ version = "latest" })
assert(latest.version == "16.3.0posix-23.1.3-14.0.0-ucrt-r1")
assert(latest.url == "https://dl.example.com/16.3-llvm.zip")
assert(latest.sha256 == sha_llvm)

-- 2. 16.2.0 prefers pure-GCC zip over -llvm- zip and normalizes uppercase sha256
local v162 = plugin:PreInstall({ version = "16.2.0" })
assert(v162.version == "16.2.0posix-23.1.3-14.0.0-ucrt-r3")
assert(v162.url == "https://dl.example.com/16.2-gcc.zip")
assert(v162.sha256 == sha_16)

-- 3. 14.2.0 skips msvcrt-only release ordered ahead of ucrt release
local v142 = plugin:PreInstall({ version = "14.2.0" })
assert(v142.version == "14.2.0posix-19.1.1-12.0.0-ucrt-r2")
assert(v142.url == "https://dl.example.com/14.2-ucrt.zip")
assert(v142.sha256 == sha_14)

-- 4. explicit snapshot tag and plain version fallback to snapshot work
local snap = plugin:PreInstall({ version = "17.0.0" })
assert(snap.version == "17.0.0-snapshot20261129posix-15.0.0-ucrt-r1")
assert(snap.url == "https://dl.example.com/17-snap.zip")
assert(snap.sha256 == sha_snap)

-- 5. missing .sha256 aborts PreInstall instead of skipping checksum
local ok_missing_sha = pcall(function()
    plugin:PreInstall({ version = "14.1.0" })
end)
assert(not ok_missing_sha, "expected missing .sha256 to abort PreInstall")

-- 6. dots in plain GCC version are literal (not Lua pattern wildcards)
local ok_wildcard = pcall(function()
    plugin:PreInstall({ version = "16x2x0" })
end)
assert(not ok_wildcard, "expected 16x2x0 not to match 16.2.0")
