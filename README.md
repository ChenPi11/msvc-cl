# msvc

Linux-native replacements for the MSBuild C++ files that Visual Studio ships,
plus a small `cl` wrapper around clang-cl. Together they let existing
`.vcxproj` projects build with mono `msbuild` or `dotnet msbuild`, without
Visual Studio, the Windows SDK or MSVC.

[简体中文](README.zh_CN.md)

## How it works

A `.vcxproj` imports three files from `$(VCTargetsPath)`:

| File | Role |
| --- | --- |
| `Microsoft.Cpp.Default.props` | Imported before the per-configuration property groups; establishes defaults, platform and toolset and imports `Microsoft.Common.props` |
| `Microsoft.Cpp.props` | Imported after the configuration groups; selects the platform toolset and derives `ConfigurationType`-dependent outputs |
| `Microsoft.Cpp.targets` | Imported last; implements `Build`/`Rebuild`/`Clean`, `ClCompile`, `Link`, `Lib` and the build-event targets |

On Windows these files come from Visual Studio and `VCTargetsPath` is supplied
by the IDE. On Linux nothing sets it, so point it at the installed directory.

Only one platform (`x64`) and one toolset (`LinuxCl`) are provided. Windows
spellings (`Win32`, `x86`, `Any CPU`) are aliased to `x64`, and Windows toolset
names (`v90` … `v145`, `ClangCl`, `LLVM`, `Llvm_ClangCl_*`) are aliased to
`LinuxCl`, so most projects build unchanged.

`Microsoft.Common.props` is not part of this repository: it is supplied by the
installed MSBuild (mono `xbuild/Current` or the dotnet SDK directory).

## Requirements

- `clang`, with the cl driver (clang-cl mode)
- `binutils` (`ar` for static libraries)
- mono `msbuild` or `dotnet msbuild`
- a `cmd.exe`-compatible `cmd` command when projects use build events
- `make` to install from source

C++ projects additionally need a C++ standard library and headers (`g++` on
most distributions; the `cl` wrapper links `libstdc++` when it is available).

## Install

### From source

```bash
make install                # PREFIX=/usr/local by default
make install PREFIX=/usr    # install into a distribution prefix
```

This installs `PREFIX/bin/cl` and the three `Microsoft.Cpp.*` files into
`PREFIX/share/msvc/`.

### Arch Linux

```bash
makepkg -si
```

installs `/usr/bin/cl` and `/usr/share/msvc/`.

### Debian

With a matching upstream tarball next to the source tree:

```bash
dpkg-buildpackage -us -uc -b
```

The packaging files live in `debian/`; the resulting package is `msvc-cl`.

## Usage

Point `VCTargetsPath` at the directory that contains the three files:

```bash
msbuild app.vcxproj /p:VCTargetsPath=/usr/share/msvc/ /p:Configuration=Debug /p:Platform=x64
dotnet msbuild app.vcxproj /p:VCTargetsPath=/usr/share/msvc/ /p:Configuration=Debug /p:Platform=x64
```

or export it once:

```bash
export VCTargetsPath=/usr/share/msvc/
```

`cl` must be on `PATH`; the packages already install it there.

A minimal project:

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

By default outputs go to `bin/x64/<Configuration>/` and intermediates to
`obj/x64/<Configuration>/`. `Application` produces `.exe`, `DynamicLibrary`
produces `.dll` and `StaticLibrary` produces `.a`; the first two are ELF files
despite the MSVC-style names.

## Build events

`PreBuildEvent`, `PreLinkEvent` and `PostBuildEvent` commands are written in
Windows `cmd` syntax. On Linux they are saved to a batch file under `IntDir`
(`<project>.PreBuildEvent.cmd`, …) and executed as `cmd /c "<batch file>"`, so
quotes, `%variables%`, `&`, `|` and redirection are interpreted by `cmd` instead
of the `/bin/sh` that MSBuild's `Exec` task uses. `Clean` removes the batch
files together with `IntDir`.

`cmd` must be installed and on `PATH`; the Arch package lists it as an optional
dependency. Set the `CmdExe` property to use a different interpreter, but keep
the name without the `.exe` suffix: mono `msbuild` hands `.exe` names to mono.
`CustomBuild` and `CustomBuildStep` commands still run through MSBuild's
`Exec`, i.e. `/bin/sh` on Linux.

## Supported

- `ConfigurationType`: `Application`, `DynamicLibrary`, `StaticLibrary`, `Utility`
- `ClCompile`, including precompiled headers (`PrecompiledHeader`,
  `PrecompiledHeaderFile`, `PrecompiledHeaderOutputFile`)
- `Link` and `Lib`, `AdditionalOptions`, optimization and runtime-library
  metadata
- pre/post-build events, `CustomBuild`, `CustomBuildStep`, `CopyFileToFolders`
- project-to-project references, `GetTargetPath`, `Build`, `Rebuild` and `Clean`
- `CharacterSet` (`Unicode` adds `_UNICODE;UNICODE`, `MultiByte` adds `_MBCS`)

## Not implemented

Windows-only machinery is intentionally absent: resource compilation (`.rc`),
MIDL, manifests, BSCMAKE, C++/CLI, WinRT/UWP, NuGet/vcpkg/Visual Studio
integration, `Microsoft.Build.CppTasks.*`, tlogs and the file tracker.

Incremental builds use source, header and project timestamps. Touching a header
rebuilds every translation unit in the project, which is coarser than the MSVC
file tracker but needs no database.

Since the compiler is clang in cl mode, only clang-cl-supported switches are
understood and the output uses the host ELF ABI.

## cl wrapper

`cl` is a thin bash wrapper that runs `clang --driver-mode=cl` with the target
set to the host triple. It adds the GNU driver's default include and library
search paths, which the cl driver does not add by itself, moves existing files
after `/link` in front of it, links `libstdc++` when present, and translates
`/DLL` to a shared-library link (`-Xlinker -shared`), which the cl driver would
otherwise ignore on ELF and link an executable instead.

| Variable | Default | Meaning |
| --- | --- | --- |
| `CL_WRAPPER_CLANG` | `clang` | clang driver |
| `CL_WRAPPER_CLANGXX` | `clang++` | clang++ driver |
| `CL_WRAPPER_TARGET` | `clang -dumpmachine` | target triple |
| `CL_WRAPPER_VERBOSE` | `0` | set to `1` to print the final command line |

## Customization hooks

The Windows import hooks are preserved:

- `ImportBefore/Default/*.props` and `ImportAfter/Default/*.props`
- `ImportBefore/Targets/*.targets` and `ImportAfter/Targets/*.targets`
- `ForceImportAfterCppDefaultProps`, `ForceImportBeforeCppProps`,
  `ForceImportAfterCppProps`, `ForceImportBeforeCppTargets`,
  `ForceImportAfterCppTargets`
- `Platforms/<Platform>/Platform.props` and
  `Platforms/<Platform>/PlatformToolsets/<Toolset>/Toolset.props|targets`

## Repository layout

```text
cl                          cl wrapper (installed as bin/cl)
Makefile                    all / install
Microsoft.Cpp.Default.props
Microsoft.Cpp.props
Microsoft.Cpp.targets
PKGBUILD                    Arch Linux package (msvc-cl)
debian/                     Debian packaging (msvc-cl, 3.0 (quilt))
LICENSE                     The Unlicense
```

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) and
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).

## License

Released into the public domain under [The Unlicense](LICENSE).
