-- Hyprland config
--  Base / look & feel: most-racist-rice-V2 (Zeibytes)
--  Atajos y animaciones: trunixarch (SoyTrunix)
-- https://wiki.hypr.land/Configuring/Start/

local home    = os.getenv("HOME")
local hyprDir = home .. "/.config/hypr"

------------------
---- MONITORS ----
------------------

hl.monitor({ output = "eDP-1", mode = "1920x1080@60", position = "0x0", scale = 1 })
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@100", position = "1920x0", scale = 1 })
hl.monitor({ output = "", mode = "highrr", position = "auto", scale = 1 })

---------------------
---- MY PROGRAMS ----
---------------------

local terminal = "kitty"
local fileMgr  = "thunar"
local menu     = "rofi -show drun -theme " .. home .. "/.config/rofi/theme.rasi -i -fade-in 150"

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
	hl.exec_cmd("xrdb -merge " .. home .. "/.Xresources")
	hl.exec_cmd("waybar")
	hl.exec_cmd("hypridle")
	hl.exec_cmd("hyprpaper")
	hl.exec_cmd("dunst")
	hl.exec_cmd("wl-paste --type text --watch cliphist store")
	hl.exec_cmd("wl-paste --type image --watch cliphist store")
	-- Listener de eventos de Hyprland (ver display-watcher.sh): reactiva el
	-- panel interno (eDP-*) si se desconecta el monitor externo mientras
	-- estaba elegido "solo externo" y la laptop queda sin ninguna pantalla
	-- activa. Lockfile propio via flock, sobrevive reinicios de Hyprland
	-- sin duplicarse. Log en ~/.cache para debug.
	hl.exec_cmd(hyprDir .. "/display-watcher.sh >> " .. home .. "/.cache/hypr-display-watcher.log 2>&1 &")
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_SIZE", "18")
hl.env("HYPRCURSOR_SIZE", "18")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("GTK_THEME", "Adwaita:dark")

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
	general = {
		gaps_in = 2,
		gaps_out = 4,
		border_size = 1,
		col = {
			active_border = { colors = { "rgba(f0843cff)", "rgba(ffb26bff)" }, angle = 45 },
			inactive_border = "rgba(5a4636aa)",
		},
		resize_on_border = false,
		allow_tearing = false,
		layout = "dwindle",
	},

	decoration = {
		rounding = 8,
		active_opacity = 1.0,
		inactive_opacity = 1.0,

		shadow = {
			enabled = false,
			range = 3,
			render_power = 3,
			color = 0xee1a1a1a,
		},

		blur = {
			enabled = false,
			size = 6,
			passes = 2,
			vibrancy = 0.1696,
		},
	},
})

-----------------------------------
---- ANIMACIONES (trunixarch) ----
-----------------------------------

hl.config({ animations = { enabled = true } })
hl.curve("myBezier", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.animation({ leaf = "windows",    enabled = true, speed = 3, bezier = "myBezier" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 3, bezier = "default", style = "popin 80%" })
hl.animation({ leaf = "border",     enabled = false })
hl.animation({ leaf = "fade",       enabled = true, speed = 3, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "default", style = "slidefade" })

----------------
---- LAYOUT ----
----------------

hl.config({
	dwindle = { preserve_split = true },
	master = { new_status = "master" },
	scrolling = { fullscreen_on_one_column = true },
})

------------------
----  CURSOR  ----
------------------

hl.config({
	cursor = {
		no_hardware_cursors = true,
	},
})

----------------
----  MISC  ----
----------------

hl.config({
	misc = {
		force_default_wallpaper = 0,
		disable_hyprland_logo = true,
	},
})

---------------
---- INPUT ----
---------------

hl.config({
	input = {
		kb_layout = "latam",
		kb_variant = "",
		kb_model = "",
		kb_options = "",
		kb_rules = "",
		follow_mouse = 1,
		sensitivity = 0,
		accel_profile = "flat",
		touchpad = {
			natural_scroll = false,
		},
	},
})

hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "workspace",
})

--------------------------------
---- ATAJOS (trunixarch) ----
--------------------------------

local mainMod          = "SUPER"
local mouse            = { mouse = true }
local locked_repeating = { locked = true, repeating = true }

-- Aplicaciones
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal))
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd("missioncenter"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileMgr))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock --config " .. hyprDir .. "/hyprlock.conf"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(hyprDir .. "/wallpaper-menu.sh"))
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd(hyprDir .. "/clipboard-menu.sh"))
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd(
	'dunstctl set-paused toggle; dunstctl history-clear; notify-send -h "string:x-dunst-stack-tag:dnd-toggle" -t 2000 "Notifications" "$(dunstctl is-paused | grep -q true && echo Disabled || echo Enabled)"'))
hl.bind(mainMod .. " + W", hl.dsp.exec_cmd(hyprDir .. "/network-menu.sh"))
hl.bind(mainMod .. " + period", hl.dsp.exec_cmd("rofimoji --action copy --selector rofi"))
hl.bind(mainMod .. " + X", hl.dsp.exec_cmd(hyprDir .. "/display-menu.sh"))

-- Ventanas
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exit())
hl.bind(mainMod .. " + V", hl.dsp.window.float())
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))

-- Mover foco
for _, dir in ipairs({ "left", "right", "up", "down" }) do
	hl.bind(mainMod .. " + " .. dir, hl.dsp.focus({ direction = dir }))
end

-- Workspaces 1-9 (SUPER + n: cambiar; SUPER + SHIFT + n: mover ventana)
for i = 1, 9 do
	hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = tostring(i) }))
	hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = tostring(i) }))
end

-- Mouse: mover y redimensionar ventanas
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), mouse)
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), mouse)
-- SUPER + X reubicado a SUPER + ALT + X: resize de ventanas por teclado+mouse
-- (equivalente a mantener SUPER+ALT+X y arrastrar con el mouse). Se libero
-- SUPER + X porque ahora abre el menu de disposicion de pantallas (abajo).
-- SUPER + ALT + X no estaba en uso y mantiene la mnemotecnia de la "X".
hl.bind(mainMod .. " + ALT + X", hl.dsp.window.resize(), mouse)

-- Capturas
hl.bind("Print", hl.dsp.exec_cmd('grim -g "$(slurp)" - | wl-copy'))
hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd("grim - | wl-copy"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd('grim -g "$(slurp)" - | wl-copy'))

-- Audio / brillo / multimedia
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd(hyprDir .. "/volume-osd.sh up"), locked_repeating)
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd(hyprDir .. "/volume-osd.sh down"), locked_repeating)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd(hyprDir .. "/volume-osd.sh mute"), locked_repeating)
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), locked_repeating)
hl.bind("CTRL + " .. mainMod .. " + X", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"))
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"))
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"))
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("XF86AudioStop",  hl.dsp.exec_cmd("playerctl stop"))
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(hyprDir .. "/brightness-osd.sh up"), locked_repeating)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(hyprDir .. "/brightness-osd.sh down"), locked_repeating)
hl.bind(mainMod .. " + ALT + up",   hl.dsp.exec_cmd(hyprDir .. "/brightness-osd.sh up"),   locked_repeating)
hl.bind(mainMod .. " + ALT + down", hl.dsp.exec_cmd(hyprDir .. "/brightness-osd.sh down"), locked_repeating)
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd(hyprDir .. "/powermenu.sh"))
hl.bind(mainMod .. " + Z", hl.dsp.exec_cmd(hyprDir .. "/bar-menu.sh bluetooth " .. hyprDir .. "/bluetooth-menu.sh"))

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

hl.window_rule({
	name = "suppress-maximize-events",
	match = { class = ".*" },
	suppress_event = "maximize",
})

hl.window_rule({
	name = "fix-xwayland-drags",
	match = {
		class = "^$",
		title = "^$",
		xwayland = true,
		float = true,
		fullscreen = false,
		pin = false,
	},
	no_focus = true,
})


hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")
