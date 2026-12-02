# msvc

在 Linux 上替代 Visual Studio 随附的 MSBuild C++ 文件，并提供一个基于
clang-cl 的 `cl` 包装脚本。两者配合可让现有的 `.vcxproj` 项目直接使用 mono
`msbuild` 或 `dotnet msbuild` 构建，不依赖 Visual Studio、Windows SDK 或 MSVC。

[English](README.md)

## 工作原理

`.vcxproj` 会从 `$(VCTargetsPath)` 导入三个文件：

| 文件 | 作用 |
| --- | --- |
| `Microsoft.Cpp.Default.props` | 在按配置的属性组之前导入；建立默认值、平台和工具集，并导入 `Microsoft.Common.props` |
| `Microsoft.Cpp.props` | 在配置属性组之后导入；选择平台工具集，推导依赖 `ConfigurationType` 的输出属性 |
| `Microsoft.Cpp.targets` | 最后导入；实现 `Build`/`Rebuild`/`Clean`、`ClCompile`、`Link`、`Lib` 及构建事件等目标 |

在 Windows 上这些文件由 Visual Studio 提供，`VCTargetsPath` 由 IDE 设置；
Linux 上没有任何程序会设置它，因此需要手动指向安装目录。

这里只提供一种平台（`x64`）和一种工具集（`LinuxCl`）。Windows 写法
（`Win32`、`x86`、`Any CPU`）会被别名到 `x64`，Windows 工具集名（`v90` …
`v145`、`ClangCl`、`LLVM`、`Llvm_ClangCl_*`）会被别名到 `LinuxCl`，因此多数
项目无需改动即可构建。

`Microsoft.Common.props` 不在本仓库中，由已安装的 MSBuild 提供（mono 的
`xbuild/Current` 或 dotnet SDK 目录）。

## 依赖

- `clang`（需要 cl 驱动，即 clang-cl 模式）
- `binutils`（静态库使用 `ar`）
- mono `msbuild` 或 `dotnet msbuild`
- 项目使用构建事件时，需要 `cmd.exe` 兼容的 `cmd` 命令
- 从源码安装时需要 `make`

C++ 项目还需要 C++ 标准库和头文件（多数发行版上是 `g++`；`cl` 包装脚本在
可用时会链接 `libstdc++`）。

## 安装

### 从源码

```bash
make install                # 默认 PREFIX=/usr/local
make install PREFIX=/usr    # 安装到发行版前缀
```

会安装 `PREFIX/bin/cl`，三个 `Microsoft.Cpp.*` 文件安装到
`PREFIX/share/msvc/`。

### Arch Linux

```bash
makepkg -si
```

安装 `/usr/bin/cl` 和 `/usr/share/msvc/`。

### Debian

在源码树旁准备好对应的上游 tarball 后：

```bash
dpkg-buildpackage -us -uc -b
```

打包文件位于 `debian/`，生成的包名为 `msvc-cl`。

## 使用

把 `VCTargetsPath` 指向包含这三个文件的目录：

```bash
msbuild app.vcxproj /p:VCTargetsPath=/usr/share/msvc/ /p:Configuration=Debug /p:Platform=x64
dotnet msbuild app.vcxproj /p:VCTargetsPath=/usr/share/msvc/ /p:Configuration=Debug /p:Platform=x64
```

或在环境中一次性设置：

```bash
export VCTargetsPath=/usr/share/msvc/
```

`cl` 必须在 `PATH` 中；通过软件包安装时已经满足。

最小项目示例：

```xml
<Project DefaultTargets="Build" xmlns="http://schemas.microsoft.com/developer/msbuild/2003">
  <ItemGroup Label="ProjectConfigurations">
    <ProjectConfiguration Include="Debug|x64">
      <Configuration>Debug</Configuration>
      <Platform>x64</Platform>
    </ProjectConfiguration>
  </ItemGroup>
  <PropertyGroup Label="Globals">
    <ProjectGuid>{11111111-2222-3333-4444-555555555555}</ProjectGuid>
    <RootNamespace>hello</RootNamespace>
    <ConfigurationType>Application</ConfigurationType>
  </PropertyGroup>
  <Import Project="$(VCTargetsPath)\Microsoft.Cpp.Default.props" />
  <PropertyGroup Label="Configuration">
    <ConfigurationType>Application</ConfigurationType>
    <PlatformToolset>LinuxCl</PlatformToolset>
  </PropertyGroup>
  <Import Project="$(VCTargetsPath)\Microsoft.Cpp.props" />
  <ItemGroup>
    <ClCompile Include="hello.cpp" />
  </ItemGroup>
  <Import Project="$(VCTargetsPath)\Microsoft.Cpp.targets" />
</Project>
```

默认输出到 `bin/x64/<Configuration>/`，中间文件在
`obj/x64/<Configuration>/`。`Application` 生成 `.exe`，`DynamicLibrary` 生成
`.dll`，`StaticLibrary` 生成 `.a`；前两者虽然沿用 MSVC 的扩展名，实际是 ELF
文件。

## 构建事件

`PreBuildEvent`、`PreLinkEvent`、`PostBuildEvent` 的命令使用 Windows `cmd`
语法。在 Linux 上会先写入 `IntDir` 下的批处理文件（`<项目>.PreBuildEvent.cmd`
等），再以 `cmd /c "<批处理文件>"` 执行，因此引号、`%变量%`、`&`、`|` 和重定向
由 `cmd` 解释，而不是 MSBuild `Exec` 在 Linux 上使用的 `/bin/sh`。`Clean` 会
连同 `IntDir` 一起删除这些批处理文件。

`cmd` 必须已安装并在 `PATH` 中；Arch 包将其列为可选依赖。可通过 `CmdExe`
属性换成其他解释器，但不要带 `.exe` 后缀：mono `msbuild` 会把 `.exe` 名称交给
mono 执行。注意 `CustomBuild` 和 `CustomBuildStep` 的命令仍走 MSBuild 的
`Exec`，在 Linux 上即 `/bin/sh`。

## 已支持

- `ConfigurationType`：`Application`、`DynamicLibrary`、`StaticLibrary`、`Utility`
- `ClCompile`，包括预编译头（`PrecompiledHeader`、`PrecompiledHeaderFile`、
  `PrecompiledHeaderOutputFile`）
- `Link` 和 `Lib`、`AdditionalOptions`、优化和运行时库元数据
- 构建前/后事件、`CustomBuild`、`CustomBuildStep`、`CopyFileToFolders`
- 项目引用、`GetTargetPath`、`Build`、`Rebuild`、`Clean`
- `CharacterSet`（`Unicode` 追加 `_UNICODE;UNICODE`，`MultiByte` 追加 `_MBCS`）

## 未实现

有意去掉了仅 Windows 需要的机制：资源编译（`.rc`）、MIDL、清单、BSCMAKE、
C++/CLI、WinRT/UWP、NuGet/vcpkg/Visual Studio 集成、`Microsoft.Build.CppTasks.*`、
tlog 和文件跟踪器。

增量构建基于源文件、头文件和项目的时间戳。修改头文件会重编译项目内所有翻译
单元，比 MSVC 的文件跟踪器粗糙，但不需要数据库。

由于编译器是 cl 模式下的 clang，只支持 clang-cl 能识别的开关，输出使用宿主
机的 ELF ABI。

## cl 包装脚本

`cl` 是一个很薄的 bash 包装脚本：以宿主三元组为目标执行
`clang --driver-mode=cl`，补上 cl 驱动不会自行添加的 GNU 驱动默认头文件和库
搜索路径，把 `/link` 之后已存在的文件移到前面，在可用时链接 `libstdc++`，
并把 `/DLL` 转换为共享库链接（`-Xlinker -shared`），否则 cl 驱动在 ELF 上会
忽略它而链接成可执行文件。

| 变量 | 默认值 | 含义 |
| --- | --- | --- |
| `CL_WRAPPER_CLANG` | `clang` | clang 驱动 |
| `CL_WRAPPER_CLANGXX` | `clang++` | clang++ 驱动 |
| `CL_WRAPPER_TARGET` | `clang -dumpmachine` | 目标三元组 |
| `CL_WRAPPER_VERBOSE` | `0` | 设为 `1` 时打印最终命令行 |

## 自定义钩子

保留了 Windows 上的导入钩子：

- `ImportBefore/Default/*.props` 和 `ImportAfter/Default/*.props`
- `ImportBefore/Targets/*.targets` 和 `ImportAfter/Targets/*.targets`
- `ForceImportAfterCppDefaultProps`、`ForceImportBeforeCppProps`、
  `ForceImportAfterCppProps`、`ForceImportBeforeCppTargets`、
  `ForceImportAfterCppTargets`
- `Platforms/<Platform>/Platform.props` 和
  `Platforms/<Platform>/PlatformToolsets/<Toolset>/Toolset.props|targets`

## 仓库结构

```text
cl                          cl 包装脚本（安装为 bin/cl）
Makefile                    all / install
Microsoft.Cpp.Default.props
Microsoft.Cpp.props
Microsoft.Cpp.targets
PKGBUILD                    Arch Linux 打包（msvc-cl）
debian/                     Debian 打包（msvc-cl，3.0 (quilt)）
LICENSE                     The Unlicense
```

## 参与贡献

见 [CONTRIBUTING.md](CONTRIBUTING.md) 和
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)。

## 许可证

以 [The Unlicense](LICENSE) 释放到公有领域。
