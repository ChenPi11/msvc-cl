# Maintainer: ChenPi11 <wushengwuxi-msctinoulk@outlook.com>

pkgname=msvc-cl
pkgver=0.1
pkgrel=1
pkgdesc='MSVC-compatible C/C++ toolchain for MSBuild on Linux'
arch=('any')
url='https://unlicense.org/'
license=('Unlicense')
depends=('binutils' 'clang')
optdepends=(
  'gcc: C++ standard library and headers'
  'mono-msbuild: mono msbuild support'
  'dotnet-sdk: dotnet msbuild support'
)
source=(
  'cl'
  'Makefile'
  'Microsoft.Cpp.Default.props'
  'Microsoft.Cpp.props'
  'Microsoft.Cpp.targets'
)
sha256sums=(
  'SKIP'
  'SKIP'
  'SKIP'
  'SKIP'
  'SKIP'
)

package() {
  make install DESTDIR="$pkgdir" PREFIX=/usr
}
