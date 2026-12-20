#!/usr/bin/env bash
# tweaks.sh — réglages du préfixe rekordbox, en plus de ce que fait le paquet.
#
#   1. Polices Microsoft (Arial, Verdana, Tahoma…). Sans Arial, Wine prend une
#      police plus large et les BPM / temps des platines sont tronqués ("128....").
#   2. Mise à l'échelle de l'interface (DPI de kit.conf).
#   3. Icône du menu, extraite de rekordbox.exe (le paquet n'en fournit pas).
#
# Relançable à volonté : chaque étape ne refait que ce qui manque.
# À relancer après une mise à jour de rekordbox si l'icône change.
#
# Usage : ./tweaks.sh [--dpi N] [--fonts|--scale|--icon]   (sans option : tout)
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

DO_FONTS=0 DO_SCALE=0 DO_ICON=0
while (($#)); do
  case "$1" in
    --dpi)   DPI="${2:?--dpi demande une valeur}"; shift 2 ;;
    --fonts) DO_FONTS=1; shift ;;
    --scale) DO_SCALE=1; shift ;;
    --icon)  DO_ICON=1; shift ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) die "option inconnue : $1" ;;
  esac
done
if ((DO_FONTS + DO_SCALE + DO_ICON == 0)); then DO_FONTS=1 DO_SCALE=1 DO_ICON=1; fi

[[ -x "$RUNTIME/bin/wine" ]] || die "Wine de rekordbox-wine introuvable ($RUNTIME). Lancez d'abord ./install.sh."
[[ -d "$PREFIX/drive_c" ]]   || die "préfixe introuvable ($PREFIX). Lancez d'abord : rekordbox-wine --install"

tweak_fonts() {
  step "Polices Microsoft dans le préfixe"
  local fonts="$PREFIX/drive_c/windows/Fonts"
  if [[ -f "$fonts/arial.ttf" && -f "$fonts/verdana.ttf" && -f "$fonts/tahoma.ttf" ]]; then
    ok "Arial, Verdana et Tahoma déjà présentes"
    return
  fi
  command -v winetricks >/dev/null || die "winetricks manquant : sudo pacman -S winetricks"
  require_rekordbox_closed
  WINEPREFIX="$PREFIX" WINE="$RUNTIME/bin/wine" WINESERVER="$RUNTIME/bin/wineserver" \
    WINEDEBUG=-all winetricks -q --unattended corefonts tahoma
  [[ -f "$fonts/arial.ttf" ]] || die "les polices ne se sont pas installées (voir la sortie de winetricks)"
  ok "polices installées"
}

tweak_scale() {
  step "Mise à l'échelle : $DPI DPI ($((DPI * 100 / 96)) %)"
  [[ "$DPI" =~ ^[0-9]+$ ]] && ((DPI >= 96 && DPI <= 288)) || die "DPI invalide : $DPI (96 à 288)"
  rbwine reg add 'HKCU\Control Panel\Desktop' /v LogPixels /t REG_DWORD /d "$DPI" /f >/dev/null 2>&1
  # La clé de polices propre à Wine agrandit le texte une deuxième fois :
  # le texte déborde alors de ses cases. On la retire si elle existe.
  rbwine reg delete 'HKCU\Software\Wine\Fonts' /v LogPixels /f >/dev/null 2>&1 || true
  ok "appliqué (prend effet au prochain lancement de rekordbox)"
}

tweak_icon() {
  step "Icône et entrée de menu"
  local exe tmp sizes
  exe="$(latest_rekordbox_exe)"
  [[ -n "$exe" ]] || die "rekordbox.exe introuvable dans le préfixe"
  command -v 7z >/dev/null || die "7z manquant : sudo pacman -S 7zip"
  python3 -c 'import PIL' 2>/dev/null || die "Pillow manquant : sudo pacman -S python-pillow"

  tmp="$(mktemp -d)"
  7z e -y -o"$tmp" "$exe" '.rsrc/*/ICON/*' >/dev/null
  # Script Python à part, lancé en mode isolé (-I) : il lit des fichiers extraits d'un .exe.
  sizes="$(python3 -I - "$tmp" "$HOME/.local/share/icons/hicolor" <<'EOF'
import os, sys
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
done = []
for f in sorted(os.listdir(src)):
    if not f.lower().endswith(".ico"):
        continue
    im = Image.open(os.path.join(src, f)); im.load()
    n = im.size[0]
    d = os.path.join(dst, f"{n}x{n}", "apps"); os.makedirs(d, exist_ok=True)
    im.convert("RGBA").save(os.path.join(d, "rekordbox-wine.png"))
    done.append(str(n))
print(" ".join(done))
EOF
)"
  rm -rf "$tmp"
  [[ -n "$sizes" ]] || die "aucune icône trouvée dans $exe"
  ok "icônes installées ($sizes px)"

  # Copie utilisateur de l'entrée du paquet, avec l'icône en plus.
  # Elle remplace /usr/share/applications/rekordbox-wine.desktop sans le modifier.
  install -Dm644 /dev/stdin "$HOME/.local/share/applications/rekordbox-wine.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=rekordbox (Wine)
Comment=rekordbox sous Wine, avec les correctifs de rekordbox-wine
Exec=rekordbox-wine
Icon=rekordbox-wine
Terminal=false
Categories=AudioVideo;Audio;Music;
StartupWMClass=rekordbox.exe
EOF
  gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" >/dev/null 2>&1 || true
  command -v kbuildsycoca6 >/dev/null && kbuildsycoca6 >/dev/null 2>&1 || true
  ok "entrée « rekordbox (Wine) » mise à jour"
}

((DO_FONTS)) && tweak_fonts
((DO_SCALE)) && tweak_scale
((DO_ICON))  && tweak_icon
step "Réglages terminés"
