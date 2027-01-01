-- Configuration Hyprland.
-- Documentation : https://wiki.hypr.land/Configuring/

local maison = os.getenv("HOME")
local ile    = maison .. "/.local/bin/ile"

---------------------------------------------------------------- Écrans
-- 1920 / 1.5 = 1280, 1080 / 1.5 = 720
hl.monitor({ output = "eDP-1", mode = "1920x1080@60", position = "0x0", scale = 1.5 })
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })   -- écrans externes

---------------------------------------------------------------- Programmes
local terminal     = "kitty"
local gestionnaire = "nemo"
local menu         = "fuzzel"
local capture      = [[grim -g "$(slurp -d)" - | wl-copy]]

---------------------------------------------------------------- Démarrage
hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("wl-paste --watch cliphist store")
    hl.exec_cmd("sleep .1 && " .. ile .. " on")   -- lance aussi le fond d'écran
    -- capot : la session s'en charge, pour verrouiller avant la veille
    hl.exec_cmd("systemd-inhibit --what=handle-lid-switch --mode=block --who=Interface --why='Verrouille avant la veille' sleep infinity")
end)

---------------------------------------------------------------- Environnement
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("QT_ENABLE_HIGHDPI_SCALING", "1")
hl.env("QT_SCALE_FACTOR_ROUNDING_POLICY", "PassThrough")
-- Les applis Qt suivent la couleur de la barre, si qt5ct et qt6ct sont installés
local qtct = io.open("/usr/lib/qt6/plugins/platformthemes/libqt6ct.so")
if qtct then qtct:close(); hl.env("QT_QPA_PLATFORMTHEME", "qt5ct") end
hl.env("GDK_SCALE", "1")
hl.env("GDK_DPI_SCALE", "1")

---------------------------------------------------------------- Apparence
hl.config({
    general = {
        gaps_in = 5, gaps_out = 10, border_size = 2,
        col = {
            active_border   = { colors = { "rgba(33ccffee)", "rgba(00ff99ee)" }, angle = 45 },
            inactive_border = "rgba(595959aa)",
        },
        resize_on_border = false, allow_tearing = false, layout = "dwindle",
    },
    decoration = {
        rounding = 4, rounding_power = 2, active_opacity = 1.0, inactive_opacity = 1.0,
        shadow = { enabled = true, range = 4, render_power = 3, color = "rgba(1a1a1aee)" },
        blur   = { enabled = true, size = 3, passes = 1, vibrancy = 0.1696 },
    },
    animations = { enabled = true },
    -- Applis X11 dessinées aux vrais pixels de l'écran au lieu d'être agrandies (elles étaient pixelisées) ; leur taille est réglée par net-appli
    xwayland   = { force_zero_scaling = true },
    dwindle    = { preserve_split = true },
    master     = { new_status = "master" },
    -- Une touche ou la souris rallume toujours l'écran, même si la barre a planté
    misc       = { allow_session_lock_restore = true, force_default_wallpaper = 0, disable_hyprland_logo = true, key_press_enables_dpms = true, mouse_move_enables_dpms = true },
    -- Jeux en plein écran affichés sans passer par Hyprland ; gestion HDR coupée (écrans classiques)
    render     = { direct_scanout = 2, cm_enabled = false },
    input = {
        kb_layout = "fr", follow_mouse = 1, sensitivity = 0,
        touchpad = { natural_scroll = false },
    },
})

hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.23, 1 },    { 0.32, 1 } } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear",         { type = "bezier", points = { { 0, 0 },       { 1, 1 } } })
hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1 } } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 } } })

for _, a in ipairs({
    { "global",        1,    "default" },
    { "border",        0.8,  "easeOutQuint" },
    { "windows",       0.8,  "easeOutQuint" },
    { "windowsIn",     0.8,  "easeOutQuint", "popin 87%" },
    { "windowsOut",    0.8,  "linear",       "popin 87%" },
    { "fadeIn",        0.8,  "almostLinear" },
    { "fadeOut",       0.46, "almostLinear" },
    { "fade",          0.03, "quick" },
    { "layers",        0.81, "easeOutQuint" },
    { "layersIn",      0.8,  "easeOutQuint", "fade" },
    { "layersOut",     0.5,  "linear",       "fade" },
    { "fadeLayersIn",  0.79, "almostLinear" },
    { "fadeLayersOut", 0.39, "almostLinear" },
    { "workspaces",    0.94, "almostLinear", "fade" },
    { "workspacesIn",  0.21, "almostLinear", "fade" },
    { "workspacesOut", 0.94, "almostLinear", "fade" },
    { "zoomFactor",    0.8,  "quick" },
}) do
    hl.animation({ leaf = a[1], enabled = true, speed = a[2], bezier = a[3], style = a[4] })
end

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

---------------------------------------------------------------- Raccourcis
local function lance(touche, commande, options) hl.bind(touche, hl.dsp.exec_cmd(commande), options) end

lance("SUPER + Q", terminal)
hl.bind("SUPER + C", hl.dsp.window.close())
hl.bind("SUPER + M", hl.dsp.exit())
lance("SUPER + E", gestionnaire)
hl.bind("SUPER + F", hl.dsp.window.fullscreen_state({ internal = 3, client = -1 }))
lance("SUPER + SPACE", menu)
lance("SUPER + O", capture)
lance("SUPER + L", ile .. " verrouille")
lance("SUPER + D", ile .. " appel musique")

lance("switch:on:Lid Switch", ile .. " capot", { locked = true })
lance("SUPER + I", ile .. " appel musique")
lance("SUPER + N", ile .. " appel notifications")
lance("SUPER + V", ile .. " appel copies")
lance("SUPER + A", ile .. " appel applis")

for _, d in ipairs({ "left", "right", "up", "down" }) do
    hl.bind("SUPER + " .. d, hl.dsp.window.move({ direction = d, group_aware = true }))
end

-- Touches 1 à 0 du clavier français : codes 10 à 19
for i = 1, 10 do
    local touche = "code:" .. (9 + i)
    hl.bind("SUPER + " .. touche, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + SHIFT + " .. touche, hl.dsp.window.move({ workspace = i }))
end

local repete = { locked = true, repeating = true }
lance("XF86AudioRaiseVolume", "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+", repete)
lance("XF86AudioLowerVolume", "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-", repete)
lance("XF86AudioMute", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle", repete)
lance("XF86AudioMicMute", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle", repete)
lance("XF86MonBrightnessUp", ile .. " lumiere +5 osd", repete)
lance("XF86MonBrightnessDown", ile .. " lumiere -5 osd", repete)

lance("XF86AudioNext", "playerctl next", { locked = true })
lance("XF86AudioPause", "playerctl play-pause", { locked = true })
lance("XF86AudioPlay", "playerctl play-pause", { locked = true })
lance("XF86AudioPrev", "playerctl previous", { locked = true })

---------------------------------------------------------------- Fenêtres
-- Une appli ne peut plus s'agrandir toute seule à l'ouverture (kitty le faisait) : l'écran est partagé
hl.window_rule({ name = "pas-d-agrandissement", match = { class = ".*" }, suppress_event = "maximize" })

---------------------------------------------------------------- Réglages faits depuis la barre
pcall(dofile, maison .. "/.config/hypr/ile-reglages.lua")
pcall(dofile, maison .. "/.config/hypr/ile-couleur.lua")
