#!/bin/bash
# Enlève l'animation de démarrage : retour à un démarrage simple. Garde l'écran de connexion, le réglage du menu et ses entrées de secours.
# La nouvelle image de démarrage est construite à côté et vérifiée avant d'être mise en place. Remettre une vidéo : mettre-video.sh
set -Eeuo pipefail
[ "$(id -u)" = 0 ] || exec sudo "$0" "$@"
U=${SUDO_USER:-$(id -un "${PKEXEC_UID:-0}")}; [ "$U" != root ] || { echo "à lancer depuis un compte normal, avec sudo ou pkexec"; exit 1; }
ICI=$(dirname "$(realpath "$0")"); T=/usr/share/plymouth; D=/etc/systemd/system/plymouth-quit.service.d
export PATH=/usr/local/sbin:/usr/local/bin:/usr/bin LANG=C.UTF-8
exec > >(tee "$ICI/retrait-video.log") 2>&1
A=$(mktemp -d); cp -p /etc/mkinitcpio.conf "$A/"; cp -p /etc/default/grub "$A/grub"; cp /boot/grub/grub.cfg /boot/initramfs-linux.img "$A/"
annule(){ echo "ÉCHEC ligne $1 : remise en état"; trap - ERR; set +e
  cp -p "$A/mkinitcpio.conf" /etc/mkinitcpio.conf; cp -p "$A/grub" /etc/default/grub; cp "$A/grub.cfg" /boot/grub/; cp "$A/initramfs-linux.img" /boot/initramfs-linux.img
  rm -f /boot/essai-simple.img /boot/grub/grub.cfg.neuf; sync; echo ANNULÉ; exit 1; }
trap 'annule $LINENO' ERR
sed -i -E 's/^(HOOKS=\(.*) plymouth /\1 /' /etc/mkinitcpio.conf
grep -q '^HOOKS=(base systemd .*block filesystems' /etc/mkinitcpio.conf
sed -i 's/quiet splash[^"]*"/quiet"/' /etc/default/grub; bash -n /etc/default/grub
mkinitcpio -k /boot/vmlinuz-linux -g /boot/essai-simple.img
L=$(lsinitcpio /boot/essai-simple.img)
for f in i915.ko ext4 usr/lib/systemd/systemd nvme usr/bin/fsck; do grep -q "$f" <<<"$L" || { echo "manque : $f"; false; }; done
if grep -q plymouthd <<<"$L"; then echo "plymouth encore présent"; false; fi
grub-mkconfig -o /boot/grub/grub.cfg.neuf; grub-script-check /boot/grub/grub.cfg.neuf
if grep -q splash /boot/grub/grub.cfg.neuf; then echo "splash encore présent"; false; fi
grep -q custom.cfg /boot/grub/grub.cfg.neuf; grep -q 'root=UUID=' /boot/grub/grub.cfg.neuf
mv -f /boot/essai-simple.img /boot/initramfs-linux.img; mv -f /boot/grub/grub.cfg.neuf /boot/grub/grub.cfg; sync
cmp <(lsinitcpio /boot/initramfs-linux.img) <(printf '%s\n' "$L")
trap - ERR
rm -rf "$D" /etc/systemd/system/plymouth-start.service.d /usr/local/lib/demarrage-attente $T/themes/demarrage $T/demarrage-suite; systemctl daemon-reload
pacman -R --noconfirm plymouth || echo "plymouth non retiré (sans effet sur le démarrage)"
rm -rf "$A"; chown $U:$U "$ICI/retrait-video.log"; echo TERMINÉ
