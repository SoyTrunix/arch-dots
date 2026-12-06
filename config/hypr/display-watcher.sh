#!/bin/bash
# display-watcher.sh
# Listener de eventos de Hyprland para el bug real reportado: si el usuario
# elige "solo externo" desde display-menu.sh (eDP-1 queda disabled=true,
# HDMI-A-1 activo) y DESPUES desconecta fisicamente el cable del externo,
# Hyprland no reactiva solo el eDP-1 interno -> la laptop queda con la
# pantalla en negro, sin ningun monitor activo, hasta reconectar a ciegas o
# reiniciar sesion.
#
# Se conecta al socket de eventos IPC de Hyprland
# ($XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock, que
# emite una linea de texto por evento, ej. "monitorremoved>>HDMI-A-1") con
# `socat -u UNIX-CONNECT:... -` (confirmado instalado en este sistema; no
# hay `nc` disponible) y, cuando llega un evento `monitorremoved`, consulta
# `hyprctl monitors all -j`: si TODOS los monitores reportados quedaron
# disabled=true (es decir, el que se desconecto era el unico activo, y
# el/los que quedan seguian apagados desde una eleccion previa del menu),
# reactiva el/los monitor(es) interno(s) (eDP-*) detectados dinamicamente
# con la misma funcion `detect_laptop` que usa display-menu.sh (ambos
# scripts hacen `source` de display-common.sh para no duplicar la logica).
#
# Importante: si en cambio queda al menos un monitor activo (ej. el usuario
# eligio "solo externo" y el externo sigue conectado, o desconecto el
# externo pero la laptop ya estaba activa) este script NO hace nada -
# `all_monitors_disabled` da falso y el loop simplemente sigue escuchando.
#
# Se lanza una sola vez desde el bloque hl.on("hyprland.start", ...) de
# hyprland.lua (mismo patron que waybar/hypridle/hyprpaper/dunst/cliphist:
# proceso en background con `&`, log redirigido a un archivo en ~/.cache
# para poder debuguear). Usa un lockfile en /tmp (via `flock`, no solo
# `pgrep`) para garantizar que nunca haya dos instancias compitiendo si
# Hyprland se reinicia o el script se relanza a mano.

set -uo pipefail

# shellcheck source=display-common.sh
source "$(dirname "${BASH_SOURCE[0]}")/display-common.sh"

LOCKFILE="/tmp/hypr-display-watcher.lock"
exec 200>"$LOCKFILE"
if ! flock -n 200; then
    echo "$(date -Iseconds) ya hay una instancia corriendo (lock $LOCKFILE tomado), saliendo." >&2
    exit 0
fi
# A partir de aca el lock queda retenido mientras el proceso (fd 200) viva;
# se libera solo si el proceso muere, evitando duplicados.

SOCKET="$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock"

if [[ ! -S "$SOCKET" ]]; then
    echo "$(date -Iseconds) no se encontro el socket de eventos de Hyprland en $SOCKET, saliendo." >&2
    exit 1
fi

echo "$(date -Iseconds) display-watcher iniciado, escuchando $SOCKET" >&2

handle_monitor_removed() {
    local monitors_json
    monitors_json="$(get_monitors_json)" || return 0

    if ! all_monitors_disabled "$monitors_json"; then
        # Sigue habiendo al menos un monitor activo (caso normal: el
        # usuario eligio "solo externo" y el externo sigue conectado, o
        # se desconecto el externo pero la laptop ya estaba activa). No
        # hacer nada.
        return 0
    fi

    echo "$(date -Iseconds) monitorremoved detectado y TODOS los monitores quedaron disabled, reactivando interno(s)..." >&2

    local laptop
    laptop="$(detect_laptop "$monitors_json")"
    if [[ -z "$laptop" ]]; then
        echo "$(date -Iseconds) no se detecto ningun monitor interno (eDP-*) para reactivar." >&2
        return 0
    fi

    local out
    out="$(enable_monitor "$laptop")"
    if [[ "$out" == "ok" ]]; then
        echo "$(date -Iseconds) $laptop reactivado correctamente." >&2
        notify-send "Displays" "Se desconecto el monitor externo y no quedaba ninguna pantalla activa: $laptop reactivado automaticamente." 2>/dev/null || true
    else
        echo "$(date -Iseconds) error reactivando $laptop: $out" >&2
    fi
}

# Loop principal: socat reconecta solo no, asi que si el socket se cae
# (ej. Hyprland se reinicio) se vuelve a intentar la conexion indefinidamente
# con un pequeno backoff, en vez de terminar el script.
while true; do
    socat -u UNIX-CONNECT:"$SOCKET" - 2>/dev/null | while IFS='>' read -r event rest; do
        # Las lineas vienen con formato "evento>>argumentos" -> con IFS='>'
        # y dos campos read, "rest" le va a quedar con un ">" de prefijo
        # residual (por el doble >>) seguido de los argumentos; a nosotros
        # solo nos importa el nombre del evento, asi que alcanza con
        # comparar el primer campo.
        if [[ "$event" == "monitorremoved" ]]; then
            handle_monitor_removed
        fi
    done
    echo "$(date -Iseconds) conexion al socket de eventos perdida (Hyprland reiniciado?), reintentando en 2s..." >&2
    sleep 2
done
