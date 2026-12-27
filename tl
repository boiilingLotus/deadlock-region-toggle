#!/usr/bin/env bash
# Deadlock region toggle. Requires regionlock (https://github.com/gegnep/regionlock).
set -euo pipefail

DIR="$(cd -P "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"

usage() {
    cat <<'EOF'
Uso: tl <comando> [argumentos]

  tl na                      Bloquea toda LatAm (por defecto al arrancar).
  tl sa                      Bloquea solo Brazil (gru).
  tl off                     Apaga del todo: quita reglas y desactiva el arranque.
  tl on                      Enciende y reactiva el arranque con la selección guardada.
  tl status                  Muestra si está encendido, el modo y los PoP bloqueados.
  tl list                    Lista relays con país/ciudad, región y estado.
  tl block <pop|región> ...  Bloquea PoPs o regiones y aplica.
  tl unblock <pop|región> ... Desbloquea y aplica.
  tl allow <pop|región> ...  Bloquea todo salvo lo indicado y aplica.
  tl reset                   Quita todos los bloqueos y aplica.
  tl gui                     Abre la interfaz gráfica (Linux, GTK).

Ejemplos: tl block gru scl   |   tl unblock sa   |   tl allow na
EOF
}

status_cmd() {
    local state enabled pops
    enabled="$(systemctl is-enabled regionlock.service 2>/dev/null || true)"
    if [ "$enabled" != "enabled" ]; then
        echo "Programa apagado (arranque desactivado)."
        echo "Para encenderlo: tl on"
        return
    fi
    if ! state="$(regionlock status 2>&1)"; then
        echo "No se pudo leer el estado de regionlock:"
        echo "$state"
        return 1
    fi
    echo "$state"
    pops="$(printf '%s\n' "$state" | grep -o 'POPs=[0-9]*' | head -1 | cut -d= -f2 || true)"
    case "${pops:-}" in
        4) echo "Modo actual: NA (toda LatAm bloqueada)." ;;
        1) echo "Modo actual: SA (solo Brazil bloqueada)." ;;
        0) echo "Sin bloqueos (todas las regiones disponibles)." ;;
        *) echo "Selección personalizada (${pops:-0} PoP bloqueados)." ;;
    esac
}

cmd="${1:-}"
case "$cmd" in
    na)
        regionlock block sa
        regionlock apply --yes
        echo "Modo NA: LatAm bloqueada."
        ;;
    sa)
        regionlock unblock eze lim scl
        regionlock apply --yes
        echo "Modo SA: solo Brazil (gru) bloqueada; el resto de LatAm disponible."
        ;;
    off)
        regionlock teardown --yes
        regionlock disable-persist --yes
        echo "Programa apagado: sin reglas y sin arranque automático."
        ;;
    on)
        regionlock enable-persist --yes
        regionlock apply --yes
        echo "Programa encendido con la selección guardada."
        ;;
    status)
        status_cmd
        ;;
    list)
        regionlock list
        ;;
    block|unblock|allow)
        shift
        if [ "$#" -eq 0 ]; then
            echo "Faltan PoPs o regiones para $cmd." >&2
            usage >&2
            exit 2
        fi
        regionlock "$cmd" "$@"
        regionlock apply --yes
        ;;
    reset)
        regionlock reset
        regionlock apply --yes
        echo "Todos los bloqueos retirados."
        ;;
    gui)
        exec python3 "$DIR/gui.py"
        ;;
    ''|-h|--help|help)
        usage
        ;;
    *)
        echo "Comando desconocido: $cmd" >&2
        usage >&2
        exit 2
        ;;
esac
