# Île, un bureau complet pour Hyprland

Une interface de bureau pour **Arch Linux** et **Hyprland** : un rail latéral, un tiroir de réglages, des widgets, un écran de verrouillage, un écran de connexion et une animation de démarrage, tous dans le même style.

![Le bureau](docs/bureau.png)

| Applications | Agenda et minuteur |
|---|---|
| ![Applications](docs/applis.png) | ![Agenda](docs/horloge.png) |
| **Couleurs** | **Avec une fenêtre** |
| ![Couleurs](docs/couleurs.png) | ![Fenêtre](docs/fenetre.png) |
| **Verrouillage** | **Connexion** |
| ![Verrouillage](docs/verrou.png) | ![Connexion](docs/connexion.png) |

## Ce que ça fait

- **Rail latéral** : bureaux, applications épinglées et ouvertes, musique, notifications, volume, VPN, batterie et heure.
- **Tiroir** : 14 pages (applications, presse-papiers, dossiers, capture et enregistrement d'écran, agenda, état du PC, fond d'écran…) et 10 pages de réglages avancés (Wi-Fi, Bluetooth, son, écrans, clavier, fenêtres, énergie…).
- **Une seule couleur à choisir** : elle s'applique à la barre, aux contours de fenêtres, aux applications GTK et Qt, au terminal, à VS Code, à l'écran de verrouillage et à l'écran de connexion.
- **Widgets** : heure, météo avec la course du soleil, charge et température des composants, temps de jeu, liste de tâches.
- **Deux personnages** qui montrent l'activité en cours : l'un pour [Claude Code](https://claude.com/claude-code) sur ce PC, l'autre, **Hermes**, pour un assistant hébergé ailleurs (facultatif).
- **Fond animé**, arrêté dès qu'une fenêtre le cache.
- **Demande de mot de passe administrateur** intégrée à l'interface (agent Polkit).

## Comment c'est fait

| Partie | Techniques |
|---|---|
| Rail, tiroir, widgets, verrouillage | QML avec [Quickshell](https://quickshell.org), PAM, Polkit, PipeWire, MPRIS, UPower |
| Lecteur de fond animé | C, protocoles Wayland `layer-shell` et `viewporter` |
| Thème des applications, outils | Python, Bash, CSS pour GTK 3, GTK 4 et Firefox |
| Gestionnaire de fenêtres | Hyprland, configuration en Lua |
| Écran de connexion | Thème SDDM (Qt 6) |
| Animation de démarrage | Plymouth, GRUB, systemd |

Quelques choix :

- **Peu de consommation au repos.** Une page du tiroir n'est chargée que quand elle est ouverte, les mesures s'arrêtent quand personne ne les regarde et les personnages ralentissent sur batterie.
- **Un lecteur de fond écrit en C.** `ile-fond` lit un petit format compressé, pour les boucles de 480 pixels de large au plus. Les autres vidéos passent par `mpvpaper`.
- **Un verrouillage avec secours.** Si l'écran animé s'arrête, `hyprlock` prend la suite et la session reste protégée.
- **Un démarrage qui se répare.** La nouvelle image de démarrage est construite à côté et vérifiée avant d'être mise en place. Si un démarrage échoue, le menu GRUB revient tout seul.
- **Une animation à 60 images par seconde.** Mesuré sur un portable Intel de 11e génération : 328 images affichées sur 335.

## Installation

Il faut une session Hyprland récente (configuration en Lua). Tous les paquets ne sont pas forcément dans les dépôts officiels, certains peuvent venir de l'AUR.

- **Nécessaire** : `quickshell hyprland hyprlock python ffmpeg grim slurp wl-clipboard cliphist playerctl cava libnotify`
- **Polices** : Roboto, JetBrains Mono et Symbols Nerd Font
- **Fond animé** : `gcc` et `wayland-scanner` pour `ile-fond`, ou `mpvpaper`

```sh
git clone https://github.com/vulpisec/arch-hyprland-ile
cd arch-hyprland-ile
./installer.sh              # ajouter --firefox pour le thème Firefox
```

Le script n'a pas besoin des droits administrateur. Il garde une copie des fichiers qu'il remplace, dont `hyprland.lua`, dans `~/.local/state/ile/`. Ouvre ensuite une session Hyprland, ou lance `ile on`.

Pour créer le fond des captures : `python3 share/ile/genere-fond.py`, puis `ile fond ~/Pictures/Fonds-animes/courbes.mp4`.

### Parties qui touchent au système

Les dossiers `demarrage/` et `systeme/` ne sont **pas** installés par `installer.sh`. Ils ont été écrits pour une seule machine (GRUB, mkinitcpio avec systemd, puce graphique Intel, racine en ext4). Ils sont là comme exemple : lis-les et adapte-les avant de les lancer. `installer-video.sh` s'attend aussi à trouver dans GRUB une entrée de secours « Arch Linux (sans animation) ».

## Raccourcis principaux

| Touches | Action |
|---|---|
| `Super` + `A` | Applications |
| `Super` + `I` | Musique |
| `Super` + `N` | Notifications |
| `Super` + `V` | Presse-papiers |
| `Super` + `Q` / `E` | Terminal / fichiers |
| `Super` + `F` / `C` | Plein écran / fermer |
| `Super` + `L` | Verrouiller |
| `Super` + `1` à `0` | Changer de bureau |

## Organisation

```
config/      Quickshell (rail, tiroir, widgets, verrouillage), Hyprland, systemd
bin/         commandes : ile (fond, couleur, verrouillage, captures…), net-appli, claude-*
share/       scripts, lecteur de fond en C, dessin des personnages, thème GTK
demarrage/   animation Plymouth, menu GRUB, thème SDDM
firefox/     thème Firefox
systeme/     réglages d'énergie
```

## Inspiration et crédits

- L'idée de départ vient de [De-Bland](https://debland.app/), une application payante pour Windows. Ce projet n'y est pas lié. Il n'en reprend **ni code, ni image, ni icône**, et son apparence est différente. Si tu es sous Windows, va voir leur travail.
- Les personnages et le fond sont dessinés par les scripts du dépôt.
- Les fichiers `share/ile/fond-src/*.xml` sont des descriptions de protocoles Wayland. Ils gardent leurs auteurs et leur licence, indiqués en tête de fichier.
- La météo vient d'[Open-Meteo](https://open-meteo.com/).
- Projet réalisé avec l'aide de [Claude Code](https://claude.com/claude-code). « Claude » est une marque d'Anthropic, qui n'est pas liée à ce projet.

## Licence

[MIT](LICENSE)
