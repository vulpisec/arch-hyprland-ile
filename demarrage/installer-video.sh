#!/bin/bash
# Installe le démarrage direct (menu caché) et la vidéo préparée par mettre-video.sh, qui lance ce script en administrateur.
# La nouvelle image de démarrage est construite à côté et vérifiée avant d'être mise en place. Retirer : retirer-video.sh
set -Eeuo pipefail
[ "$(id -u)" = 0 ] || exec sudo "$0" "$@"
U=${SUDO_USER:-$(id -un "${PKEXEC_UID:-0}")}; [ "$U" != root ] || { echo "à lancer depuis un compte normal, avec sudo ou pkexec"; exit 1; }
ICI=$(dirname "$(realpath "$0")"); T=/usr/share/plymouth; D=/etc/systemd/system/plymouth-quit.service.d
export PATH=/usr/local/sbin:/usr/local/bin:/usr/bin LANG=C.UTF-8
exec > >(tee "$ICI/installation-video.log") 2>&1
[ -s "$ICI/plymouth/demarrage/f0.png" ]; [ -s "$ICI/plymouth/demarrage-suite/f99.bmp" ]; [ "$(df --output=avail -m /usr | tail -1)" -gt 4000 ]; while pgrep -x pacman >/dev/null; do sleep 2; done
A=$(mktemp -d); cp -p /etc/default/grub "$A/grub"; [ -e /boot/grub/custom.cfg ] || : > /boot/grub/custom.cfg; cp /boot/grub/grub.cfg /boot/grub/custom.cfg /boot/grub/grubenv /boot/initramfs-linux.img "$A/"; cp -p /etc/mkinitcpio.conf "$A/"; cp -p /etc/systemd/system/demarrage-ok.service "$D/demarrage.conf" "$A/" 2>/dev/null || true   # absents à la première installation
annule(){ echo "ÉCHEC ligne $1 : remise en état"; trap - ERR; set +e
  cp -p "$A/grub" /etc/default/grub; cp "$A/grub.cfg" "$A/custom.cfg" "$A/grubenv" /boot/grub/; [ -e "$A/demarrage-ok.service" ] && cp -p "$A/demarrage-ok.service" /etc/systemd/system/; cp "$A/initramfs-linux.img" /boot/initramfs-linux.img; cp -p "$A/mkinitcpio.conf" /etc/mkinitcpio.conf
  rm -f /etc/systemd/system/plymouth-start.service.d/fluide.conf; rm -rf /boot/essai-demarrage.img /boot/grub/grub.cfg.neuf /boot/grub/custom.cfg.neuf; install -d "$D"; [ -e "$A/demarrage.conf" ] && cp -p "$A/demarrage.conf" "$D/"; systemctl daemon-reload; sync; echo ANNULÉ; exit 1; }
trap 'annule $LINENO' ERR
pacman -S --needed --noconfirm plymouth; install -d /etc/plymouth
grep -qE '^HOOKS=\(.*\bplymouth\b' /etc/mkinitcpio.conf || sed -i -E 's/^(HOOKS=\(base systemd) /\1 plymouth /' /etc/mkinitcpio.conf
grep -qE '^HOOKS=\(base systemd plymouth .*filesystems' /etc/mkinitcpio.conf
sed -i 's/^GRUB_CMDLINE_LINUX_DEFAULT="loglevel=3 quiet plymouth.enable=0"$/GRUB_CMDLINE_LINUX_DEFAULT="loglevel=3 quiet"/' /etc/default/grub
grep -q splash /etc/default/grub || sed -i 's/^GRUB_CMDLINE_LINUX_DEFAULT="loglevel=3 quiet"/GRUB_CMDLINE_LINUX_DEFAULT="loglevel=3 quiet splash vt.global_cursor_default=0"/' /etc/default/grub
grep -q 'quiet splash' /etc/default/grub; if grep -q 'plymouth.enable=0' /etc/default/grub; then false; fi
rm -rf $T/themes/demarrage $T/demarrage-suite; install -d $T/themes/demarrage $T/demarrage-suite
install -m644 "$ICI"/plymouth/demarrage/* $T/themes/demarrage/; install -m644 "$ICI"/plymouth/demarrage-suite/* $T/demarrage-suite/
printf '[Daemon]\nTheme=demarrage\nShowDelay=0\nDeviceTimeout=8\n' > /etc/plymouth/plymouthd.conf
# laisse la vidéo finir : le temps qu'il lui reste, 7 s au plus, et seulement si elle est affichée
install -m755 "$ICI/demarrage-attente" /usr/local/lib/demarrage-attente
# l'animation passe avant les autres programmes du démarrage (copié dans l'image de démarrage)
install -d /etc/systemd/system/plymouth-start.service.d; printf '[Service]\nNice=-15\n' > /etc/systemd/system/plymouth-start.service.d/fluide.conf
install -d "$D"; install -m755 "$ICI/demarrage-fin" "$ICI/demarrage-verifie" /usr/local/lib/
# jamais « --retain-splash » : bogue de plymouth 26.134 (minuterie sur mémoire libérée), l'animation peut planter ou garder l'écran
printf '[Service]\nExecStartPre=-/usr/local/lib/demarrage-attente\nExecStart=\nExecStart=-/usr/bin/plymouth quit\nExecStartPost=-/usr/local/lib/demarrage-fin\n' > "$D/demarrage.conf"
systemctl daemon-reload; systemd-analyze verify plymouth-quit.service || true
mkinitcpio -k /boot/vmlinuz-linux -g /boot/essai-demarrage.img
L=$(lsinitcpio /boot/essai-demarrage.img)
for f in usr/bin/plymouthd themes/demarrage/demarrage.script themes/demarrage/f0.png themes/demarrage/fin.png plymouth-start.service.d/fluide.conf plymouth/script.so renderers/drm.so i915.ko ext4 usr/lib/systemd/systemd; do grep -q "$f" <<<"$L" || { echo "manque : $f"; false; }; done
# les entrées « EFI BootNext » encombrent le menu
grep -q '^GRUB_DISABLE_BOOTNEXT=' /etc/default/grub || printf '\nGRUB_DISABLE_BOOTNEXT=true\n' >> /etc/default/grub
bash -n /etc/default/grub
# menu caché ; il revient si le démarrage précédent n'a pas atteint l'écran de connexion
sed '/^# >>> demarrage direct/,/^# <<< demarrage direct/d' "$A/custom.cfg" > /boot/grub/custom.cfg.neuf; cat "$ICI/menu-direct.cfg" >> /boot/grub/custom.cfg.neuf
grub-script-check /boot/grub/custom.cfg.neuf; [ "$(grep -c '^menuentry' /boot/grub/custom.cfg.neuf)" = "$(grep -c '^menuentry' "$A/custom.cfg")" ]
install -m644 "$ICI/demarrage-ok.service" /etc/systemd/system/demarrage-ok.service; systemctl daemon-reload; systemctl enable demarrage-ok.service
grub-mkconfig -o /boot/grub/grub.cfg.neuf; grub-script-check /boot/grub/grub.cfg.neuf; grep -q 'quiet splash' /boot/grub/grub.cfg.neuf; grep -q custom.cfg /boot/grub/grub.cfg.neuf
mv -f /boot/essai-demarrage.img /boot/initramfs-linux.img; mv -f /boot/grub/grub.cfg.neuf /boot/grub/grub.cfg; mv -f /boot/grub/custom.cfg.neuf /boot/grub/custom.cfg
grub-editenv /boot/grub/grubenv set demarrage_ok=1; sync
cmp <(lsinitcpio /boot/initramfs-linux.img) <(printf '%s\n' "$L"); trap - ERR
rm -rf "$A"; chown $U:$U "$ICI/installation-video.log"; echo TERMINÉ
