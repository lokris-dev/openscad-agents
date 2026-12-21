OpenSCAD 2026.12.19 (nightly, official AppImage https://files.openscad.org/snapshots/) packaged for Stamina Agents
nodes, Linux x86-64: the AppImage's own libraries (usr/), the system libraries it expects from Debian 13 (lib/), Mesa
software GL, Liberation fonts, and these OpenSCAD libraries (libraries/, on OPENSCADPATH by default):
- BOSL2 (BSD-2-Clause) https://github.com/BelfrySCAD/BOSL2
- gridfinity-rebuilt (MIT) https://github.com/kennetek/gridfinity-rebuilt-openscad
- openconnect (CC-BY 4.0, by mitufy) https://github.com/mitufy/opengrid-projects
Exact commits: libraries/VERSIONS.txt.
OpenSCAD is GPL-2.0-or-later; its source is at https://github.com/openscad/openscad.
Run ./openscad (headless: QT_QPA_PLATFORM=offscreen). Build script: build.sh.

## Rebuild

    ./OpenSCAD-2026.12.19-x86_64.AppImage --appimage-extract
    docker run --rm -v $PWD/squashfs-root:/in:ro -v $PWD/out:/out -v $PWD:/s:ro debian:trixie sh /s/build.sh
    # then copy the libraries listed in VERSIONS.txt into out/libraries and
    tar -C out -czf openscad-2026.12.19-linux-amd64.tar.gz --transform 's|^\./|openscad/|' .
