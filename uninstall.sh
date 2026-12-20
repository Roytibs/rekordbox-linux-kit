#!/usr/bin/env bash
# uninstall.sh — retire rekordbox-wine et les réglages du kit.
#
# Usage : ./uninstall.sh [--purge]
#   --purge   supprime aussi le préfixe (rekordbox, sa base de données,
#             vos analyses et listes de lecture locales). Irréversible.
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

PURGE=0
[[ "${1:-}" == --purge ]] && PURGE=1
rekordbox_running && die "fermez rekordbox d'abord"

step "Entrée de menu et icônes"
rm -f "$HOME/.local/share/applications/rekordbox-wine.desktop"
find "$HOME/.local/share/icons/hicolor" -name rekordbox-wine.png -delete 2>/dev/null || true
command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1 || true
ok "retirées"

step "Paquet rekordbox-wine (sudo)"
if pacman -Q rekordbox-wine-git >/dev/null 2>&1; then
  sudo pacman -R rekordbox-wine-git
else
  ok "pas installé"
fi

step "Dossier de compilation"
rm -rf "$BUILD_DIR"
ok "supprimé ($BUILD_DIR)"

if ((PURGE)); then
  step "Préfixe rekordbox ($PREFIX)"
  warn "supprime rekordbox, sa base de données et vos analyses locales"
  if confirm "Supprimer définitivement ?"; then
    rm -rf "$PREFIX"
    ok "supprimé"
  fi
else
  ok "préfixe conservé : $PREFIX (./uninstall.sh --purge pour le supprimer)"
fi
