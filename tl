#!/usr/bin/env bash
# Toggle de región para Deadlock con regionlock.
set -euo pipefail

usage() {
    cat <<'EOF'
Uso: tl <na|sa|status>

  tl na      Jugar sola: bloquea toda LatAm (eze, gru, lim, scl).
             Es el estado por defecto tras reiniciar.
  tl sa      Jugar con tu amigo: bloquea solo Brazil (gru); deja
             Argentina, Perú y Chile disponibles.
  tl status  Muestra el modo actual y el estado aplicado por regionlock.

Los cambios piden autorización de polkit/sudo al aplicar el firewall.
EOF
}

case "${1:-}" in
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
    status)
        if ! state=$(regionlock status 2>&1); then
            echo "No se pudo leer el estado de regionlock:"
            echo "$state"
            exit 1
        fi
        echo "$state"
        pops=$(printf '%s\n' "$state" | grep -o 'POPs=[0-9]*' | head -1 | cut -d= -f2 || true)
        case "${pops:-}" in
            4) echo "Modo actual: NA (toda LatAm bloqueada)." ;;
            1) echo "Modo actual: SA (solo Brazil bloqueada)." ;;
            *) echo "Modo actual: desconocido (POPs=${pops:-ninguno})." ;;
        esac
        ;;
    ''|-h|--help|help)
        usage
        ;;
    *)
        echo "Opción desconocida: $1" >&2
        usage >&2
        exit 2
        ;;
esac
