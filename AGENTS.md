# AGENTS.md

Guidance for AI coding agents working in this repository.

## What this repository is

`msvc` provides Linux replacements for Visual Studio's MSBuild C++ files
(`Microsoft.Cpp.Default.props`, `Microsoft.Cpp.props`, `Microsoft.Cpp.targets`)
and a `cl` bash wrapper around clang-cl. The goal is building `.vcxproj`
projects with mono `msbuild` or `dotnet msbuild` on Linux. See `README.md` for
user-facing documentation.

## Layout

All sources are flat in the repository root because `PKGBUILD`'s `source`
array only accepts file names without directories:

- `cl` — the wrapper, installed as `bin/cl`
- `Makefile` — `all` and `install` targets; supports `DESTDIR` and `PREFIX`
- `Microsoft.Cpp.*` — the MSBuild files
- `PKGBUILD` — Arch Linux package `msvc-cl`
- `debian/` — Debian package `msvc-cl`, source format `3.0 (quilt)`

## Hard constraints

- These files replace Visual Studio's originals. Do not reintroduce
  Windows-only dependencies: registry/VS discovery, `Microsoft.Build.CppTasks.*`,
  Windows SDK/UCRT/MSVC paths, manifests, resource compilation, MIDL,
  C++/CLI, WinRT/UWP, NuGet/vcpkg integration.
- Keep public MSBuild property, item and target names identical to the Visual
  Studio files. Projects and third-party `.props`/`.targets` rely on them.
- One platform (`x64`) and one toolset (`LinuxCl`) only. Preserve the alias
  behavior: `Win32`/`x86`/`Any CPU` → `x64`; `v90`…`v145`, `ClangCl`, `LLVM`,
  `Llvm_ClangCl_*` → `LinuxCl`.
- Tools are resolved from `PATH` via `CLToolExe`/`LinkToolExe`/`LibToolExe`.
  Do not hardcode compiler paths.
- Use forward slashes and `$(_LinuxVCTargetsPath)`; do not assume callers pass
  a trailing slash.
- `cl` is bash and must stay executable. It must not depend on anything beyond
  bash, coreutils, sed and clang.
- Build events (`PreBuildEvent`, `PreLinkEvent`, `PostBuildEvent`) run through
  `CmdExe` (default `cmd`) using a generated batch file in `IntDir`. Do not
  replace this with a direct `Exec`: MSBuild's `Exec` uses `/bin/sh` on Linux
  and would consume cmd quotes and `%variables%`.
- Do not commit build artifacts (`src/`, `pkg/`, `*.pkg.tar.zst`, `.deb`,
  `bin/`, `obj/`).

## Editing rules

- Keep the header comment block in each `Microsoft.Cpp.*` file accurate.
- XML uses two-space indentation; comments are in English.
- Prefer minimal changes; do not reformat unrelated sections.
- Because `PKGBUILD` stores sha256 sums for `cl`, `Makefile` and the three
  MSBuild files, update `sha256sums` after editing any of them and bump
  `pkgrel` for packaging changes.
- For a release, bump `pkgver` in `PKGBUILD` and add a `debian/changelog`
  entry with a matching version (`<upstream>-<revision>`).

## Verification

Run builds in the foreground; do not background them and poll with `sleep`.

Regression check with a minimal project (adjust the path):

```bash
export PATH=/path/to/msvc:$PATH
mkdir -p /tmp/vcx && cd /tmp/vcx
printf '#include <cstdio>\nint main() { std::puts("hello"); return 0; }\n' > hello.cpp
# Write hello.vcxproj using the example in README.md
VCTargetsPath=/path/to/msvc/ msbuild hello.vcxproj /nologo /v:m /p:Configuration=Debug /p:Platform=x64
VCTargetsPath=/path/to/msvc/ dotnet msbuild hello.vcxproj /nologo /v:m /p:Configuration=Debug /p:Platform=x64
test -x bin/x64/Debug/hello.exe
```

Both builders must succeed. Also check `Clean` and a `StaticLibrary`
(`ConfigurationType` → `.a`, uses `ar`) when touching related code. When
touching build events, add a `PreBuildEvent`/`PostBuildEvent` containing quotes,
`%variables%` and redirection, and verify both the command output and the
generated `obj/x64/Debug/<project>.Pre*.cmd` batch files under both builders.

Packaging checks:

```bash
makepkg --printsrcinfo >/dev/null        # validates PKGBUILD
dpkg-parsechangelog -l debian/changelog  # validates changelog
dpkg-source -b .                         # needs msvc-cl_<ver>.orig.tar.gz in ..
```

A full `dpkg-buildpackage` needs `debhelper`/`dpkg-dev`; if `debhelper` is not
installed locally, use a Debian container instead of modifying the packaging
to work around it.

## Environment notes

- Developed against mono `msbuild` 6.12 and dotnet SDK 10 on Arch Linux.
- `cl` requires `clang`; static libraries require `ar` from `binutils`.
- Build events require a `cmd.exe`-compatible `cmd` on `PATH` (`cmd-git` on the
  development machine). Do not use the `.exe` suffix with mono `msbuild`: its
  `Exec` runs such names through `mono`, which cannot load them.
- The wrapper prints its final command line when `CL_WRAPPER_VERBOSE=1`, which
  is usually the fastest way to debug a failing invocation.
