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
  'mono-msbuild: mono msbuild support'
  'dotnet-sdk: dotnet msbuild support'
  'cmd: Port of Windows command-line tools to Unix'
)
source=(
  'cl.exe'
  'profile.sh'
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
  'SKIP'
)

package() {
  make install DESTDIR="$pkgdir" PREFIX=/usr
  install -Dm755 "$srcdir/profile.sh" "$pkgdir/etc/profile.d/msvc-cl.sh"
}
