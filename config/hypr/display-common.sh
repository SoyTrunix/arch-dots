# display-common.sh
# Funciones compartidas entre display-menu.sh y display-watcher.sh para no
# duplicar la deteccion de monitor laptop/externo ni la forma de
# habilitar/deshabilitar monitores via `hyprctl eval`.
#
# Pensado para hacerse `source` desde bash con `set -euo pipefail` ya
# activo en el script que lo use. No tiene shebang propio ni se ejecuta
# solo.

# get_monitors_json
# Devuelve por stdout el JSON de `hyprctl monitors all -j` (incluye
# monitores deshabilitados, a diferencia de `hyprctl monitors -j`).
get_monitors_json() {
    hyprctl monitors all -j
}

# detect_laptop <monitors_json>
# Imprime el nombre del primer monitor interno (eDP-*) encontrado, o nada
# si no hay ninguno.
detect_laptop() {
    python3 -c '
import json, sys
data = json.load(sys.stdin)
for m in data:
    if m["name"].startswith("eDP"):
        print(m["name"])
        break
' <<<"$1"
}

# detect_external <monitors_json>
# Imprime el nombre del primer monitor NO interno encontrado, o nada si no
# hay ninguno.
detect_external() {
    python3 -c '
import json, sys
data = json.load(sys.stdin)
for m in data:
    if not m["name"].startswith("eDP"):
        print(m["name"])
        break
' <<<"$1"
}

# all_monitors_disabled <monitors_json>
# Exit status 0 (verdadero) si no queda NINGUN monitor REAL activo, es
# decir, si todos los monitores fisicos reportados por `hyprctl monitors
# all -j` estan deshabilitados (disabled = true). Exit status 1 si al menos
# uno esta activo, o si la lista de monitores fisicos viene vacia.
#
# Importante: cuando Hyprland se queda sin ningun monitor fisico activo (el
# escenario exacto de este bug), crea automaticamente un monitor headless
# llamado "FALLBACK" con disabled=false para no quedarse sin ningun
# monitor en absoluto. Ese "FALLBACK" NO es una pantalla real (no hay nada
# fisico mostrando nada - es el mismo black screen que motiva este
# watcher), asi que se excluye explicitamente del chequeo; de lo contrario
# esta funcion nunca detectaria el problema (el FALLBACK activo haria que
# "no estan todos deshabilitados" diera siempre verdadero).
all_monitors_disabled() {
    python3 -c '
import json, sys
data = json.load(sys.stdin)
real = [m for m in data if m.get("name") != "FALLBACK"]
if not real:
    sys.exit(1)
sys.exit(0 if all(m.get("disabled") for m in real) else 1)
' <<<"$1"
}

# enable_monitor <name>
# Reactiva un monitor por nombre via `hyprctl eval` (el unico mecanismo que
# funciona en este build con config Lua; ver comentarios en
# display-menu.sh). Devuelve el output crudo de `hyprctl eval`; quien llame
# decide como validar "ok".
enable_monitor() {
    local name="$1"
    hyprctl eval "hl.monitor({ output = \"$name\", disabled = false })" 2>&1
}
