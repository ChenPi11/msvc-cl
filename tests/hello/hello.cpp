#include <cstdio>

int main() {
#ifdef _DEBUG
  std::puts("hello config=Debug");
#elif defined(NDEBUG)
  std::puts("hello config=Release");
#else
  std::puts("hello config=Unknown");
#endif
  return 0;
}
