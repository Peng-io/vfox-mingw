# vfox-mingw

面向 Windows 的 [vfox](https://vfox.dev) 插件：安装 **MinGW-w64（winlibs 发行版）** 编译工具链，提供 `gcc` / `g++` / `ld` 等，可作为 Rust `x86_64-pc-windows-gnu` 目标的 linker，也可用于本地 C/C++ 编译。

> 作者：[@Peng-io](https://github.com/Peng-io)
> License：Apache-2.0（本插件）；实际分发的 MinGW-w64 / GCC 遵循各自许可证，见 [winlibs](https://winlibs.com)

## 这是什么

vfox 官方 registry 没有 MinGW 插件，这本身是一个自建的。它从 [winlibs 的 GitHub Releases](https://github.com/brechtsanders/winlibs_mingw) 拉取预编译的 MinGW-w64 工具链，SDK 名为 **`mingw64`**。

## 前置条件

- Windows 系统
- `vfox >= 0.3.0`（本机 `1.0.11` 验证通过）
- 可访问 `api.github.com`；必要时在 vfox 里配代理（`vfox config proxy.enable true` + `proxy.url`）

## 安装

### 方式一：直接 clone 源码使用（开发/自用）

```bash
# 把插件软链/复制进 vfox 插件目录
git clone https://github.com/Peng-io/vfox-mingw.git
ln -sf "$(pwd)/vfox-mingw" ~/.version-fox/plugin/mingw64
```

### 方式二：通过 release 正式分发（打 tag 后）

仓库已内置 [publish workflow](.github/workflows/publish.yaml)：推一个 `vX.Y.Z` 形式的 tag，CI 会自动打包插件、生成 manifest 并发布 release（需与 `metadata.lua` 的版本一致）。发布后即可：

```bash
vfox add --source https://github.com/Peng-io/vfox-mingw/releases/download/v0.1.0/<插件名>_0.1.0.zip
vfox search mingw64
vfox install mingw64@16.2.0   # 支持 gcc 主版本简写，如 16.2.0
```

在项目里固定版本，`.vfox.toml` 加入：

```toml
[tools]
mingw64 = "16.2.0"
```

然后一键装齐：`vfox install --all -y`

## 用法

```bash
# 临时用（需 hook 环境之外也可用 bash -c 绕过 exec 的 Windows 查找问题）
vfox use mingw64@16.2.0        # 在已激活 vfox 的 shell 里
vfox exec mingw64@16.2.0 -- bash -c 'gcc --version'
```

安装后，`gcc` / `g++` / `gcc-ar` / `gcc-ranlib` / `ld` / `windres` 等工具会注入到 PATH（`<install>/bin`）。

## 当前支持的变体

默认只认 winlibs 里 *x86_64 + posix 线程 + seh 异常 + ucrt CRT + zip* 这一组合（Rust `windows-gnu` 的标准搭配）。如需 i686 / msvcrt / 7z 等其它变体，需扩展 `lib/util.lua` 的 `isTargetAsset` 匹配逻辑。

## 已知限制（vfox 自身行为，非本插件问题）

在 Windows 上执行 `vfox exec mingw64@x -- gcc --version` 会报 `command not found`：vfox 的 `lookPathInEnv` 用 `dir\gcc`（不带 `.exe`）查文件。虽然 PATH 注入本身正确（`which gcc` 能命中），但 exec 的查找器不认 `.exe` 扩展名。绕过：

```bash
vfox exec mingw64@16.2.0 -- bash -c 'gcc --version'
```
