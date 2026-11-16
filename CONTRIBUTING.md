# Contributing

Thanks for helping improve `msvc`. This document covers how to build, test and
submit changes.

## Reporting bugs

Please include:

- the msbuild in use (`msbuild -version` or `dotnet --version`)
- `clang --version` and the distribution (`cat /etc/os-release`)
- the exact command line you ran, and the relevant `/v:diag` excerpt
- for compilation or linking failures, the output of the same command with
  `CL_WRAPPER_VERBOSE=1`
- a minimal `.vcxproj` that reproduces the problem, when possible

## Development setup

Required:

- `clang` with the cl driver
- `binutils` (`ar`)
- `make`

At least one MSBuild implementation:

- mono `msbuild` (package `mono-msbuild`)
- `dotnet msbuild` (dotnet SDK)

Projects with build events also need a `cmd.exe`-compatible `cmd` on `PATH`
(`cmd-git` on Arch).

Packaging tools are optional: `pacman`/`makepkg` on Arch, and `dpkg-dev` plus
`debhelper` on Debian.

## Build and install

```bash
make install PREFIX="$PWD/_install"
export PATH="$PWD/_install/bin:$PATH"
```

Do not commit generated `_install/`, `src/`, `pkg/` or package files.

## Testing

README.md contains a minimal `.vcxproj`. A change is expected to pass both
builders:

```bash
VCTargetsPath=/path/to/msvc/ msbuild hello.vcxproj /nologo /v:m /p:Configuration=Debug /p:Platform=x64
VCTargetsPath=/path/to/msvc/ dotnet msbuild hello.vcxproj /nologo /v:m /p:Configuration=Debug /p:Platform=x64
```

Also test the areas you touched: `Rebuild`, `Clean`, a `StaticLibrary`
(`ConfigurationType` produces `.a` through `ar`), precompiled headers, project
references, or build events (commands run through `cmd`; check the generated
`IntDir/*.cmd` files and their output).

Packaging changes should be verified with:

```bash
makepkg --printsrcinfo >/dev/null
dpkg-parsechangelog -l debian/changelog
dpkg-source -b .        # requires msvc-cl_<version>.orig.tar.gz in the parent
```

## Coding guidelines

- Keep the Visual Studio property, item and target names unchanged; projects
  and third-party `.props`/`.targets` depend on them.
- Do not add Windows-only behavior (registry/VS discovery, Windows SDK/UCRT/
  MSVC paths, `Microsoft.Build.CppTasks.*`, resources, MIDL, manifests,
  C++/CLI, WinRT/UWP, NuGet/vcpkg integration).
- Use forward slashes and `$(_LinuxVCTargetsPath)`; do not require callers to
  pass a trailing slash.
- Keep `cl` dependent only on bash, coreutils, sed and clang, and keep it
  executable.
- XML uses two-space indentation and English comments. Preserve the header
  comment block in each `Microsoft.Cpp.*` file.
- Keep sources flat in the repository root; `PKGBUILD` cannot reference files
  in subdirectories.

## Packaging

`msvc-cl` is packaged for Arch (`PKGBUILD`) and Debian (`debian/`, source
format `3.0 (quilt)`).

- Arch: `PKGBUILD` lists the source files directly and pins their sha256 sums.
  After editing any of them, refresh `sha256sums` (for example with
  `updpkgsums`) and bump `pkgrel`.
- Debian: add a `debian/changelog` entry for every upload, using `dch` or by
  editing the file. The version must have the form `<upstream>-<revision>`,
  matching the `msvc-cl_<upstream>.orig.tar.gz` tarball name.
- Full Debian builds need `debhelper`; if it is unavailable, build inside a
  Debian container rather than weakening the packaging.

## Commits and pull requests

- Keep one logical change per commit and use a short imperative subject, for
  example `targets: pass /MP through to cl`.
- Explain the reason in the body when it is not obvious.
- State what you tested (mono msbuild, dotnet msbuild, `Clean`, packaging).
- Keep `README.md` and `README.zh_CN.md` in sync when user-facing behavior
  changes.

## License

Contributions are released into the public domain under
[The Unlicense](LICENSE).
