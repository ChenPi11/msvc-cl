// Microsoft C/C++ language extensions, as accepted by clang in cl mode.
#include <cstddef>
#include <cstdio>

// __declspec(dllexport) on a data symbol.
__declspec(dllexport) int exported_value = 42;

// __declspec(align) / __declspec(noinline).
__declspec(align(16)) struct AlignedBlock {
  int value;
};

__declspec(noinline) static int noinline_add(int value) { return value + 1; }

// __forceinline.
static __forceinline int forceinline_add(int value) { return value + 2; }

// __stdcall / __cdecl.
static int __stdcall stdcall_mul(int value) { return value * 3; }
static int __cdecl cdecl_sub(int value) { return value - 4; }

// __int64 / unsigned __int64.
static __int64 big_value = 1LL << 40;
static unsigned __int64 ubig_value = 1ULL << 48;

// __declspec(thread) TLS.
__declspec(thread) static int tls_value = 7;

// __pragma and the MSVC warning syntax.
#define SUPPRESS(x) __pragma(x)
SUPPRESS(warning(push))
SUPPRESS(warning(disable : 4996))
static int unused_parameter(int value) { return value - value; }
SUPPRESS(warning(pop))

int main() {
  const bool ok = exported_value == 42 &&
                  alignof(AlignedBlock) == 16 &&
                  noinline_add(1) == 2 &&
                  forceinline_add(1) == 3 &&
                  stdcall_mul(2) == 6 &&
                  cdecl_sub(5) == 1 &&
                  big_value == (1LL << 40) &&
                  ubig_value == (1ULL << 48) &&
                  tls_value == 7 &&
                  unused_parameter(1) == 0;
  std::puts(ok ? "extensions ok" : "extensions failed");
  return ok ? 0 : 1;
}
