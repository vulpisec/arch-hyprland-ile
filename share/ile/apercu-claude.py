"""Aperçu des fils de Claude suivis sur ce PC, lu dans leur historique local : marche même quand l'accès à distance est coupé. Lecture seule."""
import calendar, glob, json, os, re, subprocess, time
M = os.path.expanduser("~"); fils = []; projet = ""
def heure(t):
    j = time.localtime(t); return time.strftime("%H:%M" if time.strftime("%F", j) == time.strftime("%F") else "%d/%m à %H:%M", j)
sess = {}
for f in glob.glob(M + "/.claude/sessions/*.json"):
    try:
        d = json.load(open(f))
        if os.path.exists("/proc/%d" % d["pid"]): sess[d["sessionId"]] = d.get("status", "idle")
    except Exception: pass
for f in sorted(glob.glob(M + "/.claude/projects/*/*.jsonl"), key=os.path.getmtime, reverse=True)[:4]:
    if time.time() - os.path.getmtime(f) > 7 * 86400: continue
    with open(f, "rb") as h:
        h.seek(max(0, os.path.getsize(f) - 3_000_000)); brut = h.read().decode(errors="replace")
    ids = re.findall(r'thread_id\\*":\s*\\*"(cmsg_\w+)', brut); ch = re.findall(r"project/(chan_\w+)", brut)
    if not ids: continue
    if ch: projet = "https://claude.ai/code/project/" + ch[-1]
    liste = message = action = ""; quand = os.path.getmtime(f)
    for l in brut.split("\n"):
        if '"tool_use"' not in l: continue
        try: o = json.loads(l); blocs = o["message"]["content"]
        except Exception: continue
        for b in blocs if isinstance(blocs, list) else []:
            if b.get("type") != "tool_use": continue
            if o.get("timestamp"): quand = calendar.timegm(time.strptime(o["timestamp"][:19], "%Y-%m-%dT%H:%M:%S"))
            n, i = b["name"], b["input"]
            if n.endswith("update_progress_checklist"): liste = i.get("text", "")
            elif n.endswith("post_message"): message = i.get("text", "")
            elif i.get("description"): action = i["description"]
    L = [x.strip() for x in liste.split("\n") if x.strip()]
    propre = re.sub(r"\s+", " ", re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", re.sub(r"```\w*|[*`#|]", "", message))).strip()
    fils.append(dict(id=ids[-1], titre=L[0] if L else "Fil de Claude", etapes=[x for x in L[1:] if x[0] in "✓✱○"], action=action, message=propre[:260] + ("…" if len(propre) > 260 else ""),
                     heure=heure(quand), etat=sess.get(os.path.basename(f)[:-6], "ferme"), ))
for x in fils: x["url"] = projet + "?thread=" + x["id"] if projet else "https://claude.ai/code"
dist = subprocess.run(["pgrep", "-f", "^([^ ]*/)?claude remote-control"], capture_output=True).returncode == 0
souci = ""
if dist and subprocess.run(["systemctl", "--user", "is-active", "-q", "claude-acces"]).returncode == 0:   # lancé par le bouton : son journal dit s'il a échoué
    inv = subprocess.run(["systemctl", "--user", "show", "-P", "InvocationID", "claude-acces"], capture_output=True, text=True).stdout.strip()
    j = subprocess.run(["journalctl", "--user", "-o", "cat", "--no-pager", "-n", "40", "_SYSTEMD_INVOCATION_ID=" + inv], capture_output=True, text=True).stdout
    e = re.findall(r"^Error: (.*)", re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", "", j), re.M)
    if e: souci = e[-1][:160]; dist = False
print(json.dumps(dict(distance=dist, souci=souci, projet=projet or "https://claude.ai/code", fils=fils), ensure_ascii=False))
