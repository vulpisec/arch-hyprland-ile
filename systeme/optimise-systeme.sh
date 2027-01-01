#!/bin/bash
# Réglages système : machines virtuelles à la demande, processeur économe sur batterie. Retour : optimise-systeme.sh retour
set -Eeuo pipefail
[ "$(id -u)" = 0 ] || { echo "à lancer en administrateur"; exit 1; }
if [ "${1:-}" = retour ]; then
  systemctl enable libvirtd.service; rm -f /etc/udev/rules.d/60-energie.rules /usr/local/lib/energie; udevadm control --reload; echo RETOUR; exit
fi
# 1. machines virtuelles : service lancé à l'ouverture de virt-manager, plus à chaque démarrage
systemctl is-enabled --quiet libvirtd.socket
systemctl disable libvirtd.service; systemctl enable libvirtd.socket libvirtd-ro.socket libvirtd-admin.socket
# 2. processeur plus économe sur batterie, réglage habituel sur secteur
cat > /usr/local/lib/energie <<'Y'
#!/bin/sh
for f in /sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference; do echo "$1" > "$f"; done
Y
chmod 755 /usr/local/lib/energie
cat > /etc/udev/rules.d/60-energie.rules <<'Y'
SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="0", RUN+="/usr/local/lib/energie balance_power"
SUBSYSTEM=="power_supply", KERNEL=="AC", ATTR{online}=="1", RUN+="/usr/local/lib/energie balance_performance"
Y
udevadm verify /etc/udev/rules.d/60-energie.rules; udevadm control --reload; udevadm trigger --action=change /sys/class/power_supply/AC; udevadm settle
cat /sys/class/power_supply/AC/online /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference; systemctl is-enabled libvirtd.service libvirtd.socket || true
echo TERMINÉ
