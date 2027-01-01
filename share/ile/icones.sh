#!/bin/sh
# Chemins des icônes demandées (nom, tabulation, fichier), en 256 px ou au plus près. Pour les applis installées après le lancement de la barre.
for n in "$@"; do
  for d in 256x256 512x512 scalable 192x192 128x128 96x96 64x64 48x48 32x32; do
    for b in "$HOME/.local/share/icons/hicolor" /usr/share/icons/hicolor /var/lib/flatpak/exports/share/icons/hicolor; do
      for x in png svg; do f="$b/$d/apps/$n.$x"; [ -f "$f" ] && { printf '%s\t%s\n' "$n" "$f"; continue 4; }; done
    done
  done
  for f in "/usr/share/pixmaps/$n.png" "/usr/share/pixmaps/$n.svg" "/usr/share/pixmaps/$n.xpm"; do [ -f "$f" ] && { printf '%s\t%s\n' "$n" "$f"; break; }; done
done
exit 0
