#!/bin/bash
# État d'un assistant personnel hébergé ailleurs : écrit « travaille » ou « repos », une ligne par changement.
# Le compte distant ne sait lancer que la commande de lecture (restrict,command="…" dans authorized_keys) : jamais de contenu, jamais de terminal.
trap 'kill $! 2>/dev/null; exit' TERM INT EXIT
[ -n "$1" ] || exit 0
sleep 1   # évite une connexion à chaque simple passage sur le bureau
while :; do
  ssh -n -T -o BatchMode=yes -o ConnectTimeout=5 -o ServerAliveInterval=20 -o ServerAliveCountMax=2 -o IdentitiesOnly=yes \
    -i "$HOME/.ssh/assistant_statut" "$1" 2>/dev/null &
  wait $!; sleep 30 & wait $!
done
