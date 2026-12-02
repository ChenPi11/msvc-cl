#!/usr/bin/env bash
#
# cl - a thin cl.exe-compatible wrapper around clang's cl driver.
#
# clang already implements the cl command line, but its cl driver does not add
# the GNU driver's default include and library search paths.  Infer them from
# the GNU drivers before running clang, and pass them through:
#
#   include dirs   -Xclang -internal-isystem -Xclang <dir>
#   library dirs   -Xlinker -L<dir>
#   libstdc++      -Xlinker --as-needed -Xlinker -lstdc++ -Xlinker --no-as-needed
#
# clang-cl only understands -Xlinker options in compiler argument position and
# does not treat files placed after /link as compiler inputs.  The /link marker
# is kept for the linker options, but existing files are moved in front of it.
#
# /DLL is a link.exe switch.  On ELF targets the cl driver ignores it and links
# an executable, so it is translated to "-Xlinker -shared" here.
#
# For the same reason the cl driver compiles for PIE on ELF, which emits
# local-exec TLS relocations (R_X86_64_TPOFF32) that a shared object cannot
# contain.  clang-cl ignores -fPIC, so it is forwarded as /clang:-fPIC.
#
# MSVC-only switches that clang-cl ignores on ELF targets (/GL, /Od, /MP, ...)
# would otherwise emit -Wunused-command-line-argument for every file, so that
# warning is disabled.
#
# The target is the host's own triple, which also lets clang find the local
# GCC installation (CRT objects and the C runtime).
#
# Environment:
#   CL_WRAPPER_CLANG     clang driver             (default: clang)
#   CL_WRAPPER_CLANGXX   clang++ driver           (default: clang++)
#   CL_WRAPPER_TARGET    target triple            (default: $clang -dumpmachine)
#   CL_WRAPPER_VERBOSE   print the command line   (default: 0)

set -u

clang=${CL_WRAPPER_CLANG:-clang}
clangxx=${CL_WRAPPER_CLANGXX:-clang++}
target=${CL_WRAPPER_TARGET:-$("$clang" -dumpmachine)}
[[ -n $target ]] || { printf 'cl: cannot determine the target triple\n' >&2; exit 2; }

# Split at /link.  Files named after it belong to the linker, but clang-cl
# only treats files before /link as compiler inputs, so move them forward.
inputs=()
link_options=()
saw_link=0
in_link=0
dll=0
for arg in "$@"; do
    case "${arg,,}" in
        /dll) dll=1; continue ;;
    esac
    if [[ $arg == /link || $arg == /LINK ]]; then
        in_link=1
        saw_link=1
        continue
    fi
    if (( in_link )); then
        if [[ -e $arg ]]; then
            inputs+=("$arg")
        else
            link_options+=("$arg")
        fi
    else
        inputs+=("$arg")
    fi
done

compile_only=0
has_source=0
cxx=0
for arg in "${inputs[@]}"; do
    case "$arg" in
        /c|/C|/E|/EP|/P|/Zs) compile_only=1 ;;
    esac
    case "$arg" in
        /Tc*|/Tp*|/TC|/TP|*.c|*.cc|*.cp|*.cpp|*.cxx|*.c++|*.C|*.cppm|*.ixx|*.mpp)
            has_source=1 ;;
    esac
    case "$arg" in
        /TP|/Tp*|*.cc|*.cp|*.cpp|*.cxx|*.c++|*.C|*.cppm|*.ixx|*.mpp)
            cxx=1 ;;
    esac
done

prefix=()
suffix=()

# Default include directories, as printed by the GNU driver for this language.
if (( has_source )); then
    if (( cxx )); then
        driver=$clangxx
        language=c++
    else
        driver=$clang
        language=c
    fi
    while IFS= read -r dir; do
        [[ -n $dir ]] || continue
        prefix+=(-Xclang -internal-isystem -Xclang "$dir")
    done < <("$driver" --target="$target" -E -x "$language" - -v </dev/null 2>&1 |
        sed -n '/#include <\.\.\.> search starts here:/,/End of search list\./p' |
        sed '1d;$d;s/^[[:space:]]*//')
fi

if (( ! compile_only )); then
    # /DLL does not reach the ELF linker as a shared-library request.
    if (( dll )); then
        suffix+=(-Xlinker -shared)
    fi

    # Default library directories, as printed by the GNU driver.
    while IFS= read -r dir; do
        [[ -n $dir ]] || continue
        suffix+=(-Xlinker "-L$dir")
    done < <("$clang" --target="$target" -print-search-dirs |
        sed -n 's/^libraries: =//p' | tr ':' '\n')

    # clang-cl already links the C runtime and libc.  The C++ runtime has to be
    # requested explicitly; --as-needed keeps it out of C executables.
    stdlib=$("$clangxx" -print-file-name=libstdc++.so)
    if [[ -f $stdlib ]]; then
        suffix+=(-Xlinker --as-needed -Xlinker -lstdc++ -Xlinker --no-as-needed)
    fi
fi

cmd=("$clang" -fms-extensions --driver-mode=cl --target="$target" -Wno-unused-command-line-argument /clang:-fPIC "${prefix[@]}" "${inputs[@]}" "${suffix[@]}")
if (( saw_link )); then
    cmd+=(/link "${link_options[@]}")
fi

if [[ ${CL_WRAPPER_VERBOSE:-0} == 1 ]]; then
    printf 'cl:' >&2
    printf ' %q' "${cmd[@]}" >&2
    printf '\n' >&2
fi

exec "${cmd[@]}"
