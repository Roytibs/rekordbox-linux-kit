#!/usr/bin/env bash
# install.sh — installe rekordbox sur Arch / CachyOS / Manjaro, de bout en bout.
#
#   1. vérifications (distribution, outils)
#   2. compile le paquet rekordbox-wine (Wine 11.18 corrigé) au commit épinglé
#   3. installe le paquet                                   (sudo)
#   4. réglages système pour les contrôleurs Pioneer        (sudo)
#   5. télécharge et installe rekordbox depuis rekordbox.com
#   6. réglages du préfixe : polices, mise à l'échelle, icône (tweaks.sh)
#
# Usage : ./install.sh [options]
#   --installer FICHIER   installe ce .zip/.exe rekordbox au lieu de télécharger
#   --dpi N               mise à l'échelle (96 = 100 %, 120 = 125 %…)
#   --skip-build          ne recompile pas si le paquet est déjà installé
#   --rebuild             recompile même si le paquet est déjà installé
#   -y, --yes             ne pose aucune question
set -euo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

INSTALLER="" REBUILD=0 SKIP_BUILD=0
export ASSUME_YES=0
while (($#)); do
  case "$1" in
    --installer)  INSTALLER="${2:?--installer demande un fichier}"; shift 2 ;;
    --dpi)        DPI="${2:?--dpi demande une valeur}"; shift 2 ;;
    --skip-build) SKIP_BUILD=1; shift ;;
    --rebuild)    REBUILD=1; shift ;;
    -y|--yes)     ASSUME_YES=1; shift ;;
    -h|--help)    sed -n '2,17p' "$0"; exit 0 ;;
    *) die "option inconnue : $1" ;;
  esac
done
[[ $EUID -ne 0 ]] || die "lancez ce script en utilisateur normal, pas en root : il appelle sudo lui-même quand il le faut."

# --- 1. Vérifications --------------------------------------------------------
step "Vérifications"
command -v pacman >/dev/null || die "ce kit est prévu pour Arch et ses dérivées (pacman introuvable)."
[[ "$(uname -m)" == x86_64 ]] || die "rekordbox demande un PC x86_64."
ok "distribution basée sur Arch, x86_64"

need=(base-devel git winetricks 7zip python-pillow)
missing=()
for p in "${need[@]}"; do pacman -Qq "$p" >/dev/null 2>&1 || missing+=("$p"); done
if ((${#missing[@]})); then
  warn "paquets manquants : ${missing[*]}"
  confirm "Les installer avec sudo pacman ?" || die "installation annulée"
  sudo pacman -S --needed "${missing[@]}"
fi
ok "outils du kit présents"

# --- 2. Compilation du paquet ------------------------------------------------
installed_ver="$(pacman -Q rekordbox-wine-git 2>/dev/null | awk '{print $2}' || true)"
want_short="${UPSTREAM_COMMIT:0:7}"
if [[ -n "$installed_ver" && $REBUILD -eq 0 && ( $SKIP_BUILD -eq 1 || "$installed_ver" == *".g$want_short-"* ) ]]; then
  step "Paquet rekordbox-wine"
  ok "déjà installé ($installed_ver), compilation sautée"
  PKG=""
else
  step "Compilation de rekordbox-wine (commit $want_short) — 10 à 60 min selon le processeur"
  rm -rf "$BUILD_DIR"; mkdir -p "$BUILD_DIR"
  git clone -q "$UPSTREAM_URL" "$BUILD_DIR/src-check"
  git -C "$BUILD_DIR/src-check" checkout -q "$UPSTREAM_COMMIT" \
    || die "commit $UPSTREAM_COMMIT introuvable dans $UPSTREAM_URL"
  cp "$BUILD_DIR/src-check/packaging/PKGBUILD" "$BUILD_DIR/src-check/packaging/rekordbox-wine.install" "$BUILD_DIR/"
  rm -rf "$BUILD_DIR/src-check"
  # Épingle la source du PKGBUILD sur le commit relu, au lieu de la branche master.
  sed -i "s|^source=(\"rekordbox-wine::git+\$url.git\")|source=(\"rekordbox-wine::git+\$url.git#commit=$UPSTREAM_COMMIT\")|" "$BUILD_DIR/PKGBUILD"
  grep -q "#commit=$UPSTREAM_COMMIT" "$BUILD_DIR/PKGBUILD" \
    || die "impossible d'épingler le commit dans le PKGBUILD (son format a changé ?)"
  ok "PKGBUILD épinglé sur $UPSTREAM_COMMIT"
  # -s : makepkg installe les dépendances de compilation avec sudo pacman.
  (cd "$BUILD_DIR" && makepkg -s --needed -f) || die "échec de la compilation (journal ci-dessus)"
  PKG="$(ls -t "$BUILD_DIR"/rekordbox-wine-git-*.pkg.tar.zst | head -1)"
  ok "paquet compilé : $(basename "$PKG")"
fi

# --- 3. Installation du paquet -----------------------------------------------
if [[ -n "$PKG" ]]; then
  step "Installation du paquet (sudo)"
  sudo pacman -U --needed "$PKG"
fi
command -v rekordbox-wine >/dev/null || die "rekordbox-wine introuvable après installation"
ok "rekordbox-wine installé"

# --- 4. Réglages système -----------------------------------------------------
step "Contrôleurs Pioneer"
# Le paquet bloque snd_seq_dummy (« Midi Through ») au démarrage. S'il est déjà
# chargé, rekordbox peut se connecter à ce port virtuel au lieu du contrôleur.
if lsmod | grep -q '^snd_seq_dummy'; then
  if sudo modprobe -r snd_seq_dummy 2>/dev/null; then
    ok "module snd_seq_dummy retiré"
  else
    warn "snd_seq_dummy est utilisé : redémarrez le PC avant de brancher le contrôleur"
  fi
else
  ok "snd_seq_dummy non chargé"
fi
if ! lsmod | grep -q '^ntsync'; then
  sudo modprobe ntsync 2>/dev/null && ok "module ntsync chargé" || warn "ntsync indisponible (sera chargé au prochain démarrage)"
fi
# La règle udev du paquet ne s'applique qu'aux branchements suivants.
sudo udevadm control --reload 2>/dev/null || true
ok "règle udev rechargée — débranchez/rebranchez le contrôleur s'il est déjà connecté"

# --- 5. rekordbox ------------------------------------------------------------
step "rekordbox"
if [[ -n "$(latest_rekordbox_exe)" ]]; then
  ok "déjà installé : $(basename "$(dirname "$(latest_rekordbox_exe)")")"
elif [[ -n "$INSTALLER" ]]; then
  rekordbox-wine --install "$INSTALLER"
else
  rekordbox-wine --install --latest
fi
[[ -n "$(latest_rekordbox_exe)" ]] || die "rekordbox ne s'est pas installé"

# --- 6. Réglages du préfixe --------------------------------------------------
"$KIT_DIR/tweaks.sh" --dpi "$DPI"

step "Installation terminée"
cat <<EOF
  Lancez rekordbox depuis le menu (« rekordbox (Wine) ») ou avec : rekordbox-wine
  Diagnostic : rekordbox-wine --check   (voir README : deux avertissements sont normaux)
EOF
