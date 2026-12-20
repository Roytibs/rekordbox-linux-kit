# Fonctions partagées par les scripts du kit. À sourcer, pas à exécuter.

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../kit.conf
. "$KIT_DIR/kit.conf"

if [[ -t 1 ]]; then
  _B=$'\e[1m' _G=$'\e[32m' _Y=$'\e[33m' _R=$'\e[31m' _N=$'\e[0m'
else
  _B='' _G='' _Y='' _R='' _N=''
fi

step() { printf '\n%s==> %s%s\n' "$_B" "$*" "$_N"; }
ok()   { printf '  %sok%s    %s\n' "$_G" "$_N" "$*"; }
warn() { printf '  %swarn%s  %s\n' "$_Y" "$_N" "$*"; }
die()  { printf '%serreur :%s %s\n' "$_R" "$_N" "$*" >&2; exit 1; }

# Pose une question oui/non. Répond oui sans demander si ASSUME_YES=1.
confirm() {
  [[ "${ASSUME_YES:-0}" == 1 ]] && return 0
  local r
  read -r -p "  $* [O/n] " r
  [[ -z "$r" || "$r" =~ ^[oOyY] ]]
}

# Lance une commande Wine dans le préfixe rekordbox, avec le Wine du paquet
# (jamais le Wine du système).
rbwine() {
  WINEPREFIX="$PREFIX" WINESERVER="$RUNTIME/bin/wineserver" WINEDEBUG=-all \
    "$RUNTIME/bin/wine" "$@"
}

rekordbox_running() {
  ps -eo comm= | grep -qi '^rekordbox'
}

require_rekordbox_closed() {
  if rekordbox_running; then
    die "rekordbox est ouvert. Fermez-le puis relancez ce script (winetricks attend que tous les programmes Wine du préfixe soient arrêtés)."
  fi
}

# Dernier rekordbox.exe installé dans le préfixe (le lanceur démarre aussi le plus récent).
latest_rekordbox_exe() {
  find "$PREFIX/drive_c/Program Files/rekordbox" -maxdepth 2 -name rekordbox.exe 2>/dev/null \
    | sort -V | tail -1
}
