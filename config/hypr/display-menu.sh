#!/bin/bash
# Menu de disposicion de monitores (SUPER + X).
# Usa rofi en modo dmenu (no hay wofi instalado en este sistema).
# Detecta dinamicamente cual es el monitor "laptop" (interno, eDP-*) y cual
# es el "externo" (el resto) a partir de `hyprctl monitors all -j`, para no
# asumir nombres fijos.
#
# Parseo de JSON: no hay `jq` instalado (instalarlo requiere sudo con
# password, no disponible de forma no interactiva), así que se usa
# `python3 -c` con el modulo `json` de la stdlib, que ya esta presente en
# el sistema. Resultado equivalente, sin dependencias nuevas.

set -euo pipefail

ROFI="rofi -dmenu -fade-in 150 -theme $HOME/.config/rofi/theme.rasi -i"

MONITORS_JSON="$(hyprctl monitors all -j)"

# --- Identificar laptop (eDP-*) y externo(s) ---
LAPTOP="$(echo "$MONITORS_JSON" | python3 -c '
import json, sys
data = json.load(sys.stdin)
for m in data:
    if m["name"].startswith("eDP"):
        print(m["name"])
        break
')"

EXTERNAL="$(echo "$MONITORS_JSON" | python3 -c '
import json, sys
data = json.load(sys.stdin)
for m in data:
    if not m["name"].startswith("eDP"):
        print(m["name"])
        break
')"

MONITOR_COUNT="$(echo "$MONITORS_JSON" | python3 -c 'import json,sys; print(len(json.load(sys.stdin)))')"

if [[ -z "$LAPTOP" ]]; then
    notify-send "Displays" "No internal monitor (eDP-*) detected. Aborting."
    exit 1
fi

if [[ "$MONITOR_COUNT" -le 1 || -z "$EXTERNAL" ]]; then
    notify-send "Displays" "Only one monitor detected ($LAPTOP). Nothing to choose."
    exit 0
fi

# Anchos y escalas actuales (para calcular posiciones de las disposiciones
# lado a lado).
#
# IMPORTANTE (bug de "monitor layout overlap" corregido aca): Hyprland NO
# posiciona los monitores en pixeles fisicos crudos. La posicion ("position")
# que recibe `hl.monitor({...})` se guarda tal cual como la posicion LOGICA
# del monitor (`m_position`), mientras que el tamano con el que se la compara
# para detectar superposicion (`m_size`, usado en `logicalBox()`) es el
# tamano fisico YA DIVIDIDO por el `scale` (confirmado leyendo el source de
# Hyprland 0.57.2: `m_size = (pixelSize / m_scale).round()`). Entonces, para
# que el segundo monitor quede exactamente contiguo al primero (sin overlap
# ni gap) el offset X correcto es:
#
#       x_segundo = ancho_fisico_primero / scale_primero
#
# y NO `ancho_fisico_primero` a secas como hacia la version anterior de este
# script. En este sistema concreto ambos monitores se configuran con
# scale=1 (ver mas abajo y hyprland.lua), por lo que la division no cambia
# el numero resultante hoy, pero el calculo queda roto apenas alguno de los
# dos use scale != 1 (ej. un externo HiDPI). LAPTOP_SCALE y EXTERNAL_SCALE
# son la MISMA variable que se pasa luego a `set_monitor` (en vez de
# hardcodear "1" en cada call site) para que offset y escala aplicada nunca
# puedan desincronizarse entre si.
LAPTOP_SCALE=1
EXTERNAL_SCALE=1

read -r LAPTOP_W <<<"$(echo "$MONITORS_JSON" | python3 -c "
import json, sys
data = json.load(sys.stdin)
w = {m['name']: m['width'] for m in data}
print(w.get('$LAPTOP', 1920))
")"

# --- Tasa de refresco maxima del externo ---
# El externo (ej. HDMI-A-1 en este sistema) soporta varios modos en
# `availableModes` (string "WxH@RRHz"). En vez de hardcodear un Hz fijo (o
# confiar en que "preferred" elija el mejor), se detecta dinamicamente cual
# es el Hz mas alto, PERO solo entre los modos que estan a la resolucion
# nativa/mas alta del monitor (no el Hz mas alto a cualquier resolucion
# menor, que daria un resultado enganoso). Se usa `hyprctl monitors -j`
# (monitores activos) para leer `availableModes`; si el externo esta
# deshabilitado en este momento no tiene availableModes en "all", por eso
# el detalle de modos se intenta solo si el monitor aparece activo, con un
# fallback a "preferred" si no se puede determinar.
# Importante (ver bloque de arriba sobre el bug de overlap): ademas del modo
# "WxH@Hz" a aplicar, esto tambien calcula EXTERNAL_MODE_W, el ancho que ESE
# modo concreto va a dejar activo en el monitor externo. Es el mismo ancho
# que despues se usa para calcular el offset X del otro monitor en las
# disposiciones lado a lado, asi que ambos numeros quedan garantizados
# sincronizados (si el ancho usado para el offset viniera de una lectura
# aparte de `hyprctl monitors` tomada antes de aplicar el modo, podria no
# coincidir con la resolucion realmente aplicada en este mismo run - por
# ejemplo si el externo estaba en otra resolucion momentos antes - y eso
# tambien produce overlap).
read -r EXTERNAL_MODE EXTERNAL_MODE_W <<<"$(hyprctl monitors all -j | python3 -c "
import json, sys
data = json.load(sys.stdin)
mode = 'preferred'
width = 1920
for m in data:
    if m['name'] == '$EXTERNAL':
        width = m.get('width', 1920)
        modes = m.get('availableModes') or []
        parsed = []
        for mo in modes:
            try:
                res, hz = mo.split('@')
                w, h = res.split('x')
                hz_str = hz.rstrip('Hz')
                parsed.append((int(w), int(h), float(hz_str), hz_str))
            except ValueError:
                continue
        if parsed:
            best_area = max(w * h for w, h, _, _ in parsed)
            candidates = [p for p in parsed if p[0] * p[1] == best_area]
            candidates.sort(key=lambda p: -p[2])
            w, h, _, hz_str = candidates[0]
            mode = f'{w}x{h}@{hz_str}'
            width = w
        break
print(mode, width)
")"

# Offsets logicos (ancho fisico / scale) usados para las disposiciones lado
# a lado. Ver comentario mas arriba: hay que dividir por el scale con el que
# ESE monitor se va a configurar, no asumir scale=1.
LAPTOP_OFFSET_X=$(( LAPTOP_W / LAPTOP_SCALE ))
EXTERNAL_OFFSET_X=$(( EXTERNAL_MODE_W / EXTERNAL_SCALE ))

OPT_BOTH="Use both monitors ($LAPTOP + $EXTERNAL)"
OPT_ONLY_EXTERNAL="Use only external ($EXTERNAL) - turn off laptop"
OPT_ONLY_LAPTOP="Use only laptop ($LAPTOP)"
OPT_RIGHT="External on the right ($LAPTOP <- $EXTERNAL)"
OPT_LEFT="External on the left ($EXTERNAL -> $LAPTOP)"

MENU_ITEMS="$OPT_BOTH
$OPT_ONLY_EXTERNAL
$OPT_ONLY_LAPTOP
$OPT_RIGHT
$OPT_LEFT"

CHOICE="$(echo "$MENU_ITEMS" | $ROFI -p "Displays: " -l 5)"
[[ -z "$CHOICE" ]] && exit 0

# --- Aplicar configuración de monitor ---
# IMPORTANTE: esta instalación de Hyprland (0.57.2) usa config en Lua
# (hyprland.lua con la API `hl.*`), y en este build el comando clásico
# `hyprctl keyword monitor ...` responde "unknown request" (no-op, exit 0)
# para CUALQUIER keyword, no solo "monitor" - se probó también con
# general:gaps_in y decoration:rounding y falla igual. Es decir: con config
# Lua, el IPC "keyword" no está disponible. El mecanismo real para
# reconfigurar monitores en caliente es `hyprctl eval '<codigo lua>'`,
# invocando la misma función `hl.monitor({...})` que usa el config estático.
# Esto se confirmó contra el sistema real: `hyprctl eval 'hl.monitor({output=
# "HDMI-A-1", disabled=true})'` responde "ok" y el monitor efectivamente se
# apaga (chequeado con `hyprctl monitors all -j`), mientras que `hyprctl
# keyword monitor "HDMI-A-1,disable"` no hacía absolutamente nada (este era
# el bug real por el que el menú no hacía nada al elegir una opción).
#
# `mode` acepta "preferred" (deja que Hyprland elija) o "WxH@Hz" explícito.
# Para el externo se pasa el modo de mayor Hz detectado arriba
# (EXTERNAL_MODE); para la laptop se deja "preferred".
set_monitor() {
    local name="$1" mode="$2" position="$3" scale="${4:-1}"
    local out
    out="$(hyprctl eval "hl.monitor({ output = \"$name\", mode = \"$mode\", position = \"$position\", scale = $scale, disabled = false })" 2>&1)"
    if [[ "$out" != "ok" ]]; then
        notify-send "Displays" "Error configuring $name: $out"
        return 1
    fi
}

disable_monitor() {
    local name="$1"
    local out
    out="$(hyprctl eval "hl.monitor({ output = \"$name\", disabled = true })" 2>&1)"
    if [[ "$out" != "ok" ]]; then
        notify-send "Displays" "Error disabling $name: $out"
        return 1
    fi
}

# --- Migración de workspaces al apagar un monitor ---
# El pedido original pedía forzar explícitamente `hyprctl dispatch
# moveworkspacetomonitor <ws> <monitor>` antes de deshabilitar un monitor,
# por si la migración automática de Hyprland no alcanzara. Se investigó esto
# a fondo contra el sistema real:
#   1. La sintaxis clásica `hyprctl dispatch moveworkspacetomonitor "<ws>
#      <monitor>"` NO funciona en este build: devuelve error ("dispatch in
#      lua is a shorthand for hl.dispatch(...), your syntax might need to be
#      updated"), porque este Hyprland con config Lua also reinterpreta
#      `hyprctl dispatch` como una llamada a `hl.dispatch(...)`, que a su vez
#      exige un "dispatcher" de la tabla `hl.dsp` (ej. `hl.dsp.workspace.
#      move(...)`), no un dispatcher-string + args sueltos.
#   2. El dispatcher equivalente más cercano es `hl.dsp.workspace.move({
#      monitor = "..." })`, pero (comprobado con varias pruebas reales) solo
#      afecta al workspace ACTIVO/en foco, no admite moverEL WORKSPACE =N
#      arbitrario sin enfocarlo primero - no es un reemplazo directo y
#      confiable de "moveworkspacetomonitor".
#   3. Se probó en cambio simplemente deshabilitar un monitor con workspaces
#      y ventanas reales encima (`hl.monitor({output=X, disabled=true})`) y
#      Hyprland migró automáticamente el workspace CON sus ventanas al otro
#      monitor activo, sin ningún paso adicional (confirmado leyendo
#      `hyprctl workspaces -j` antes/después).
# Conclusión: la migración nativa de Hyprland ya cubre este caso de forma
# confiable en este sistema, y forzarla a mano requeriría una API Lua
# distinta y no documentada que no demostró ser necesaria. Por eso NO se
# fuerza manualmente - se confía en el comportamiento nativo ya verificado,
# evitando además el bug real que causaba: la llamada rota a `hyprctl
# dispatch` silenciada con `|| true` no hacía nada útil.

case "$CHOICE" in
    "$OPT_BOTH")
        set_monitor "$LAPTOP" "preferred" "0x0" "$LAPTOP_SCALE"
        set_monitor "$EXTERNAL" "$EXTERNAL_MODE" "${LAPTOP_OFFSET_X}x0" "$EXTERNAL_SCALE"
        notify-send "Displays" "Both monitors active ($EXTERNAL @ $EXTERNAL_MODE)"
        ;;
    "$OPT_ONLY_EXTERNAL")
        set_monitor "$EXTERNAL" "$EXTERNAL_MODE" "0x0" "$EXTERNAL_SCALE"
        disable_monitor "$LAPTOP"
        notify-send "Displays" "Only external ($EXTERNAL @ $EXTERNAL_MODE) active, laptop turned off"
        ;;
    "$OPT_ONLY_LAPTOP")
        set_monitor "$LAPTOP" "preferred" "0x0" "$LAPTOP_SCALE"
        disable_monitor "$EXTERNAL"
        notify-send "Displays" "Only laptop ($LAPTOP) active"
        ;;
    "$OPT_RIGHT")
        set_monitor "$LAPTOP" "preferred" "0x0" "$LAPTOP_SCALE"
        set_monitor "$EXTERNAL" "$EXTERNAL_MODE" "${LAPTOP_OFFSET_X}x0" "$EXTERNAL_SCALE"
        notify-send "Displays" "$EXTERNAL (@ $EXTERNAL_MODE) placed to the right of $LAPTOP"
        ;;
    "$OPT_LEFT")
        set_monitor "$EXTERNAL" "$EXTERNAL_MODE" "0x0" "$EXTERNAL_SCALE"
        set_monitor "$LAPTOP" "preferred" "${EXTERNAL_OFFSET_X}x0" "$LAPTOP_SCALE"
        notify-send "Displays" "$EXTERNAL (@ $EXTERNAL_MODE) placed to the left of $LAPTOP"
        ;;
    *)
        exit 0
        ;;
esac
