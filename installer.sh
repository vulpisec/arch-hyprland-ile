#!/bin/bash
# Installe l'interface pour le compte courant (aucun droit administrateur). Les fichiers remplacés sont gardés dans ~/.local/state/ile/sauvegarde-<date>.
# installer.sh [--firefox]
set -euo pipefail
ICI=$(dirname "$(realpath "$0")"); S=$HOME/.local/state/ile/sauvegarde-$(date +%F-%H%M%S)
pose(){   # pose <fichier ou dossier du dépôt> <destination>
  if [ -e "$2" ]; then mkdir -p "$S$(dirname "${2#"$HOME"}")"; cp -a "$2" "$S${2#"$HOME"}"; fi
  mkdir -p "$(dirname "$2")"; if [ -d "$1" ]; then mkdir -p "$2"; cp -r "$1/." "$2/"; else install -m "$([ -x "$1" ] && echo 755 || echo 644)" "$1" "$2"; fi; }
manque=(); for c in quickshell hyprctl hyprlock python3 ffmpeg grim slurp wl-copy cliphist playerctl cava notify-send; do command -v "$c" >/dev/null || manque+=("$c"); done
[ ${#manque[@]} = 0 ] || echo "À installer pour tout avoir : ${manque[*]}"
pose "$ICI/config/quickshell/ile" "$HOME/.config/quickshell/ile"
pose "$ICI/config/quickshell/verrou" "$HOME/.config/quickshell/verrou"
pose "$ICI/config/hypr/hyprland.lua" "$HOME/.config/hypr/hyprland.lua"
pose "$ICI/config/hypr/hyprlock-ile.conf" "$HOME/.config/hypr/hyprlock-ile.conf"
[ -e "$HOME/.config/hypr/hyprlock.conf" ] || cp "$ICI/config/hypr/hyprlock-ile.conf" "$HOME/.config/hypr/hyprlock.conf"
pose "$ICI/config/systemd/user/claude-acces.service" "$HOME/.config/systemd/user/claude-acces.service"
pose "$ICI/share/ile" "$HOME/.local/share/ile"; pose "$ICI/share/themes/Ile" "$HOME/.local/share/themes/Ile"
for f in "$ICI"/bin/*; do pose "$f" "$HOME/.local/bin/$(basename "$f")"; done
if command -v gcc >/dev/null && command -v wayland-scanner >/dev/null; then sh "$HOME/.local/share/ile/fond-src/compile.sh" || echo "Lecteur de fond non compilé : mpvpaper sera utilisé."; fi
if [ "${1:-}" = --firefox ]; then
  for p in "$HOME"/.mozilla/firefox/*.default-release; do [ -d "$p" ] || continue
    for f in userChrome.css userContent.css; do pose "$ICI/firefox/$f" "$p/chrome/$f"; done
    grep -qs legacyUserProfileCustomizations "$p/user.js" || cat "$ICI/firefox/user.js" >> "$p/user.js"; done; fi
[ -d "$S" ] && echo "Fichiers remplacés gardés dans $S"; echo "Terminé. Ouvre une session Hyprland, ou lance : ile on"
