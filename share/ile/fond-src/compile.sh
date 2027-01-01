#!/bin/sh
# Recompile le fond animé
set -e
cd "$(dirname "$0")"; mkdir -p ~/.local/opt/ile/usr/bin
for p in layer viewporter xdg-shell; do wayland-scanner private-code $p.xml $p.c; wayland-scanner client-header $p.xml $p.h; done
gcc -O3 -march=x86-64-v3 -Wall -o "${1:-$HOME/.local/opt/ile/usr/bin/ile-fond}" ile-fond.c layer.c viewporter.c xdg-shell.c -lwayland-client -lz
