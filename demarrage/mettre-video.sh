#!/bin/bash
# Met une vidéo au démarrage : mettre-video.sh <fichier>. Idéal : 1920x1080, 3 à 6,5 s, sans son. Le reste est coupé ou recadré.
set -euo pipefail
ICI=$(dirname "$(realpath "$0")"); V=$(realpath -- "$1"); [ -f "$V" ]
I=$(mktemp -d); trap 'rm -rf "$I"' EXIT
R=$(ffprobe -v error -select_streams v:0 -show_entries stream=avg_frame_rate -of csv=p=0 "$V"); R=$((${R%/*}/${R#*/}))
# sous 50 images par seconde, les images manquantes sont calculées à partir des voisines (1 à 2 minutes)
if [ "$R" -lt 50 ]; then M=",tpad=stop_mode=clone:stop=2,minterpolate=fps=60:mi_mode=mci:mc_mode=aobmc:me_mode=bidir:vsbmc=1:scd=none"; else M=",fps=60"; fi
N=$(awk -v d="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$V")" 'BEGIN{n=int(d*60+.5); print n>396?396:n}')
nice ffmpeg -v error -i "$V" -an -vf "scale=1920:1080:force_original_aspect_ratio=increase:flags=lanczos,crop=1920:1080$M" -frames:v "$N" "$I/i%04d.png" </dev/null
n=$(ls "$I" | wc -l); [ "$n" -ge 120 ] || { echo "Vidéo trop courte : $n images, il en faut 120 (2 secondes)."; exit 1; }
nice python3 "$ICI/genere-video.py" "$I"; echo "$n images prêtes ($(du -shc "$ICI"/plymouth/demarrage* | tail -1 | cut -f1))"
[ "${2:-}" = preparer ] || pkexec "$ICI/installer-video.sh"
