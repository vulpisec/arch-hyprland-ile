#!/usr/bin/env python3
"""Applique la couleur de la barre aux fenêtres et aux applis.
couleur.py '#4fc3a1' | couleur.py off"""
import colorsys, fcntl, json, os, re, subprocess, sys
H = os.path.expanduser("~"); E = H + "/.local/state/ile"
T = H + "/.local/share/themes/Ile/gtk-3.0/accent.css"
CODE = H + "/.config/Code - OSS/User/settings.json"
CLES = ["activityBarBadge.background", "activityBar.activeBorder", "badge.background", "button.background", "focusBorder",
        "progressBar.background", "statusBar.background", "tab.activeBorderTop", "textLink.foreground", "editorCursor.foreground", "list.highlightForeground"]
def sh(*a): return subprocess.run(a, capture_output=True, text=True).stdout.strip()
def ecrit(p, t):
    p = os.path.realpath(p); os.makedirs(os.path.dirname(p), exist_ok=True)
    try:
        if open(p).read() == t: return
    except OSError: pass
    with open(p + ".ile", "w") as f: f.write(t)
    try: os.chmod(p + ".ile", os.stat(p).st_mode & 0o777)
    except OSError: pass
    os.replace(p + ".ile", p)
def gs(k, v): sh("gsettings", "set", "org.gnome.desktop.interface", k, v)
def bloc(p, corps):
    """Écrit un bloc délimité dans un fichier de réglages, sans toucher au reste."""
    try: t = open(p).read()
    except OSError: t = ""
    t = re.sub(r"\n?# >>> couleur de la barre\n.*?# <<<\n", "", t, flags=re.S)
    if corps: t += ("\n" if t and not t.endswith("\n\n") else "") + "# >>> couleur de la barre\n" + corps + "# <<<\n"
    if t.strip(): ecrit(p, t)
    elif os.path.exists(p): os.unlink(p)
def code(c):
    try: d = json.load(open(CODE))
    except Exception: return          # commentaires ou fichier absent : on n'y touche pas
    w = d.get("workbench.colorCustomizations", {})
    for k in CLES: w.pop(k, None)
    for k in ("activityBarBadge.foreground", "badge.foreground", "button.foreground", "statusBar.foreground"): w.pop(k, None)
    if c:
        for k in CLES: w[k] = c
        for k in ("activityBarBadge.foreground", "badge.foreground", "button.foreground", "statusBar.foreground"): w[k] = "#11171d"
    if w: d["workbench.colorCustomizations"] = w
    else: d.pop("workbench.colorCustomizations", None)
    ecrit(CODE, json.dumps(d, indent=4, ensure_ascii=False))
def proche(c):
    n = dict(blue="#3584e4", teal="#2190a4", green="#3a944a", yellow="#c88800", orange="#ed5b00", red="#e62d42", pink="#d56199", purple="#9141ac", slate="#6f8396")
    f = lambda x: colorsys.rgb_to_hls(*[int(x[i:i+2], 16) / 255 for i in (1, 3, 5)])
    h, _, s = f(c)
    return "slate" if s < .15 else min((k for k in n if k != "slate"), key=lambda k: min(abs(f(n[k])[0] - h), 1 - abs(f(n[k])[0] - h)))
def dossiers(c):
    """Recolore les dossiers : trois teintes, avant / fond / dessin."""
    r = H + "/.local/share/icons/Ile"; m = r + "/teintes"
    if not os.path.isdir(r): return
    try: a = open(m).read().split()
    except OSError: a = ["#7e57c2", "#5d399b", "#2c1e44"]
    v = [int(c[i:i+2], 16) for i in (1, 3, 5)]
    n = ["#%02x%02x%02x" % tuple(int(x * k) for x in v) for k in (.8, .56, .26)]
    if a == n: return
    d = dict(zip(a, n)); motif = re.compile("|".join(a), re.I)
    for t in os.listdir(r):
        q = f"{r}/{t}/places"
        if os.path.islink(f"{r}/{t}") or not os.path.isdir(q): continue
        for f in os.scandir(q):
            if f.is_symlink() or not f.name.endswith(".svg"): continue
            s = open(f.path).read()
            if a[0] in s.lower(): open(f.path, "w").write(motif.sub(lambda z: d[z[0].lower()], s))
    ecrit(m, " ".join(n))
    sh("gtk-update-icon-cache", "-q", "-f", r)
def qt(c):
    """Applis Qt, par qt5ct et qt6ct (actifs seulement si les paquets sont installés)."""
    for v, n in (("5", 21), ("6", 22)):
        d = f"{H}/.config/qt{v}ct"
        if c == "off":
            for f in (d + "/colors/ile.conf", f"{d}/qt{v}ct.conf"):
                try:
                    if "ile.conf" in open(f).read() or f.endswith("ile.conf"): os.unlink(f)
                except OSError: pass
            continue
        t, b, k, g = "#e4ebf1", "#11171d", "#1a222b", "#8c9bab"
        a = [t, k, "#2b3743", "#25303b", "#0d1217", "#2a3541", t, "#ffffff", t, "#0d1217", b, "#000000", c, b, c, c, k, b, k, t, g, c][:n]
        i = list(a)
        for x in (0, 6, 8): i[x] = "#526273"
        i[12] = "#2b3743"; i[13] = g
        l = lambda q: ", ".join("#ff" + x[1:] for x in q)
        ecrit(d + "/colors/ile.conf", f"[ColorScheme]\nactive_colors={l(a)}\ndisabled_colors={l(i)}\ninactive_colors={l(a)}\n")
        f = f"{d}/qt{v}ct.conf"
        if not os.path.exists(f): ecrit(f, f"[Appearance]\ncolor_scheme_path={d}/colors/ile.conf\ncustom_palette=true\nicon_theme=Ile\nstandard_dialogs=default\nstyle=Fusion\n")
        else: os.utime(f)       # les applis ouvertes surveillent ce fichier
def main():
    c = sys.argv[1].lower()
    if c != "off" and not re.fullmatch(r"#[0-9a-f]{6}", c): sys.exit("couleur attendue : #rrggbb")
    os.makedirs(E, exist_ok=True); v = open(E + "/couleur.lock", "w"); fcntl.flock(v, fcntl.LOCK_EX)
    qt(c)
    if c == "off":
        for k in ("gtk-theme", "color-scheme", "accent-color", "icon-theme"): sh("gsettings", "reset", "org.gnome.desktop.interface", k)
        bloc(H + "/.config/kitty/kitty.conf", ""); bloc(H + "/.config/fuzzel/fuzzel.ini", ""); code(None)
        try: os.unlink(H + "/.config/hypr/ile-couleur.lua")
        except OSError: pass
        sh("hyprctl", "reload"); return
    x = c[1:]
    lua = 'hl.config({ general = { col = { active_border = "rgba(%see)" } } })\n' % x
    ecrit(H + "/.config/hypr/ile-couleur.lua", "-- Écrit par la barre : contour de la fenêtre active.\n" + lua); sh("hyprctl", "eval", lua)
    for p in ("hyprlock.conf", "hyprlock-ile.conf"):
        p = f"{H}/.config/hypr/{p}"
        try: ecrit(p, re.sub(r"(?m)^\$accent = .*$", f"$accent = rgb({x})", open(p).read()))
        except OSError: pass
    bloc(H + "/.config/kitty/kitty.conf", f"cursor {c}\ncursor_text_color #11171d\nselection_background {c}\nselection_foreground #11171d\nurl_color {c}\nactive_border_color {c}\nactive_tab_background {c}\nactive_tab_foreground #11171d\n")
    bloc(H + "/.config/fuzzel/fuzzel.ini", f"[colors]\nbackground=11171dff\ntext=e4ebf1ff\ninput=e4ebf1ff\nprompt={x}ff\nmatch={x}ff\nselection=25303bff\nselection-text=e4ebf1ff\nselection-match={x}ff\nborder={x}ff\n")
    code(c)
    ecrit(T, f"@define-color ile_accent {c};\n")
    gs("color-scheme", "prefer-dark"); gs("accent-color", proche(c))
    dossiers(c)
    # Changer de nom oblige les applis ouvertes à relire le thème
    t = "Ile-bis" if "'Ile'" in sh("gsettings", "get", "org.gnome.desktop.interface", "gtk-theme") else "Ile"
    gs("icon-theme", t); gs("gtk-theme", t)
main()
