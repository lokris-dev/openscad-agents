#!/bin/sh
# Runs inside debian:trixie (same base as agent-node). /in = extracted AppImage, /out = package tree.
set -eu
apt-get update -qq >/dev/null
apt-get install -y -qq --no-install-recommends libharfbuzz0b libfontconfig1 libfreetype6 libglx0 libegl1 libx11-6 \
  libopengl0 libxcb1 libgl1 libice6 libsm6 libgpg-error0 libxext6 libelf1t64 libglib2.0-0t64 libgraphite2-3 libpng16-16t64 libcom-err2 libwayland-server0 libxcb-glx0 libxcb-randr0 libegl-mesa0 libgl1-mesa-dri fonts-liberation fontconfig-config >/dev/null
rm -rf /out/* && mkdir -p /out/lib /out/fonts
cp -a /in/usr /out/
# system libraries the AppImage expects from the host, with their own dependencies, resolved recursively
LD_LIBRARY_PATH=/out/usr/lib ldd /out/usr/bin/openscad | awk '/=> \//{print $3}' | while read -r l; do
  b=$(basename "$l"); case "$b" in libc.so*|libm.so*|libpthread*|libdl.so*|librt.so*|ld-linux*) continue;; esac
  [ -e "/out/usr/lib/$b" ] || cp -L "$l" /out/lib/
done
for l in /usr/lib/x86_64-linux-gnu/libEGL_mesa.so.0 /usr/lib/x86_64-linux-gnu/libGLX_mesa.so.0; do cp -L "$l" /out/lib/; done
mkdir -p /out/lib/dri /out/glvnd && cp -L /usr/lib/x86_64-linux-gnu/dri/swrast_dri.so /out/lib/dri/ 2>/dev/null || true
cp -L /usr/lib/x86_64-linux-gnu/libgallium*.so /out/lib/ 2>/dev/null || true
# closure: repeat until every library of the package finds its dependencies inside it (glibc excepted)
while :; do
  added=0
  for f in /out/usr/bin/openscad /out/usr/lib/*.so* /out/lib/*.so* /out/lib/dri/*.so; do
    LD_LIBRARY_PATH=/out/usr/lib:/out/lib ldd "$f" 2>/dev/null | awk '/=> \//{print $3}'
  done | sort -u > /tmp/deps
  while read -r l; do
    case "$l" in /out/*) continue;; esac
    b=$(basename "$l"); case "$b" in libc.so*|libm.so*|libpthread*|libdl.so*|librt.so*|ld-linux*) continue;; esac
    [ -e "/out/lib/$b" ] || [ -e "/out/usr/lib/$b" ] || { cp -L "$l" /out/lib/; added=1; }
  done < /tmp/deps
  [ $added = 0 ] && break
done
sed 's|/usr/lib/x86_64-linux-gnu/|PKG/lib/|' /usr/share/glvnd/egl_vendor.d/50_mesa.json > /out/glvnd/50_mesa.json
cp /usr/share/fonts/truetype/liberation/*.ttf /out/fonts/
cat > /out/fonts.conf <<'X'
<?xml version="1.0"?><!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig><dir prefix="relative">fonts</dir><cachedir prefix="xdg">fontconfig</cachedir></fontconfig>
X
cat > /out/openscad <<'X'
#!/bin/sh
# OpenSCAD nightly packaged for Stamina Agents nodes (Linux x86-64): bundled libraries, headless Qt, Mesa software GL.
here=$(dirname "$(readlink -f "$0")")
export LD_LIBRARY_PATH="$here/usr/lib:$here/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
export FONTCONFIG_FILE="$here/fonts.conf" QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}"
export LIBGL_DRIVERS_PATH="$here/lib/dri" __EGL_VENDOR_LIBRARY_DIRS="$here/glvnd" LIBGL_ALWAYS_SOFTWARE=1
[ -n "${OPENSCADPATH:-}" ] || export OPENSCADPATH="$here/libraries"
exec "$here/usr/bin/openscad" "$@"
X
chmod 755 /out/openscad
sed -i "s|PKG/lib/|$(echo /out | sed 's/[&|]/\\&/g')/lib/|" /out/glvnd/50_mesa.json
chown -R 1000:1000 /out
for f in /out/usr/bin/openscad /out/usr/lib/*.so* /out/lib/*.so* /out/lib/dri/*.so; do LD_LIBRARY_PATH=/out/usr/lib:/out/lib ldd "$f" 2>/dev/null | grep "not found"; done | sort -u > /out/.missing
