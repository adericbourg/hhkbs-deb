#!/bin/sh
# Build a .deb of upstream hhkbs: ./build.sh <hhkbs|hhkbs-nightly> <tag|commit>
set -eu
umask 022
package=$1
ref=$2
case $package in
  hhkbs) other=hhkbs-nightly ;;
  hhkbs-nightly) other=hhkbs ;;
  *) echo "unknown package: $package" >&2; exit 1 ;;
esac

here=$(cd "$(dirname "$0")" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
src=$work/src
root=$work/root

git clone -q https://github.com/07LEE/hhkbs "$src"
git -C "$src" checkout -q "$ref"

version=$(sed -n 's/^ *VERSION \([0-9.]*\)$/\1/p' "$src/CMakeLists.txt" | head -n 1)
if [ "$package" = hhkbs-nightly ]; then
  # The commit count only grows, so APT always sees a newer version.
  version="$version+git$(git -C "$src" rev-list --count HEAD).$(git -C "$src" rev-parse HEAD | cut -c1-7)"
elif [ "$ref" != "v$version" ]; then
  echo "tag $ref does not match upstream version $version" >&2
  exit 1
fi
version="$version-$(cat "$here/REVISION")"

cmake -S "$src" -B "$work/build" -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
cmake --build "$work/build" --parallel
ctest --test-dir "$work/build" --output-on-failure
DESTDIR=$root cmake --install "$work/build" --strip

mkdir -p "$root/usr/lib/udev/rules.d" "$root/usr/share/doc/$package" "$root/DEBIAN"
mv "$root/usr/share/hhkbs/60-hhkbs.rules" "$root/usr/lib/udev/rules.d/"
for license in LICENSE DearImGui.txt GLFW.txt; do
  printf '== %s ==\n\n' "$license"
  cat "$root/usr/share/licenses/hhkbs/$license"
  echo
done > "$root/usr/share/doc/$package/copyright"
rm -r "$root/usr/share/hhkbs" "$root/usr/share/licenses"

# Upstream has no launcher entry and no icon; input-keyboard comes from the desktop's icon theme.
mkdir -p "$root/usr/share/applications"
cat > "$root/usr/share/applications/hhkbs.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=HHKBS
GenericName=Keymap Editor
Comment=Edit the keymap of an HHKB Studio keyboard
Exec=hhkbs
Icon=input-keyboard
Categories=Settings;HardwareSettings;
Keywords=HHKB;keyboard;keymap;
StartupWMClass=HHKBS
DESKTOP

# dpkg-shlibdeps only runs next to a debian/control file.
mkdir "$work/debian"
touch "$work/debian/control"
linked=$(cd "$work" && dpkg-shlibdeps -O "$root/usr/bin/hhkbs" | sed -n 's/^shlibs:Depends=//p')
# GLFW loads these with dlopen, so dpkg-shlibdeps cannot see them.
loaded="libgl1, libx11-6, libxcursor1, libxext6, libxi6, libxinerama1, libxrandr2, libxrender1"

cat > "$root/DEBIAN/control" <<CONTROL
Package: $package
Version: $version
Architecture: $(dpkg --print-architecture)
Maintainer: Alban Dericbourg <adericbourg@users.noreply.github.com>
Section: utils
Priority: optional
Homepage: https://github.com/07LEE/hhkbs
Depends: $linked, $loaded
Recommends: fontconfig, xdg-utils
Conflicts: $other
Replaces: $other
Description: Unofficial HHKB Studio keymap editor
 Graphical editor to read, change and back up the keymap profiles of the
 HHKB Studio keyboard (US layout).
CONTROL

cat > "$root/DEBIAN/postinst" <<'POSTINST'
#!/bin/sh
set -e
# Apply the udev rule to a keyboard that is already connected; there is no udev in containers.
if [ "$1" = configure ] && command -v udevadm > /dev/null; then
  udevadm control --reload-rules || true
  udevadm trigger --subsystem-match=hidraw || true
fi
POSTINST
chmod 755 "$root/DEBIAN/postinst"

mkdir -p "$here/dist"
dpkg-deb --root-owner-group --build "$root" "$here/dist/"
