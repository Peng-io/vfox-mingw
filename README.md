# vfox-mingw

面向 Windows 的 [vfox](https://vfox.dev) 插件：安装 **MinGW-w64（winlibs 发行版）** 工具链，提供 `gcc` / `g++` / `ld` 等，可作为 Rust `x86_64-pc-windows-gnu` 目标的 linker，也可用于本地 C/C++ 编译。

## 这是什么

本插件从 [winlibs 的 GitHub Releases](https://github.com/brechtsanders/winlibs_mingw) 拉取预编译的 MinGW-w64 工具链（`posix` 线程 + `ucrt` CRT + `.zip`），SDK 名为 **`mingw64`**。

## 前置条件

- Windows 系统（x86_64 或 x86）
- `vfox >= 0.3.0`（`vfox exec` 直接调用 `.exe` 建议 `vfox >= 1.1.0`）
- 可访问 `api.github.com`；必要时配置 `GITHUB_TOKEN` / `GH_TOKEN` 或在 vfox 中启用代理，也可设置 `VFOX_MINGW_API` 指向自定义 GitHub API 镜像

## 安装

从官方插件索引安装：

```bash
vfox add mingw64
vfox search mingw64
vfox install mingw64@latest     # 安装最新稳定版（跳过 snapshot 预发布版）
vfox install mingw64@16.2.0     # 支持 gcc 主版本简写，如 16.2.0
```

也可以从本仓库源码或 [Releases](https://github.com/Peng-io/vfox-mingw/releases) 下载的压缩包安装：

```bash
vfox add --source .
```

在项目里固定版本，`.vfox.toml` 加入：

```toml
[tools]
mingw64 = "16.2.0"
```

然后一键装齐：`vfox install --all -y`

## 用法

```bash
vfox search mingw64 --no-cache                     # 忽略本地缓存重新查询
vfox use mingw64@16.2.0                            # 在当前 shell 切换
vfox exec mingw64@16.2.0 -- gcc --version          # 直接执行（vfox >= 1.1.0）
```

安装后，`gcc` / `g++` / `gcc-ar` / `gcc-ranlib` / `ld` / `windres` 等工具会注入到 PATH（`<install>/bin`）。

## 变体选择与校验策略

- 仅匹配 `posix` 线程模型与 `ucrt` CRT 的 `.zip` 资产（x86_64 对应 `seh`，i686 对应 `dwarf`）。
- 同一 Release 同时提供纯 GCC 与带 `-llvm-` 的包时优先选择纯 GCC 包，仅在纯 GCC 包不存在时回退 `-llvm-` 包。
- `@latest` 优先选择最新稳定版，不自动落到 `snapshot` 预发布版；如需试用 snapshot 可通过完整版本 tag 显式安装。
- 强制下载并校验同名 `.sha256` 文件；校验文件缺失或格式无效时拒绝安装。

## 测试

```bash
vfox plugin test .
vfox plugin run . Available --json
vfox plugin run . PreInstall --input '{"version":"16.2.0"}' --json
```
