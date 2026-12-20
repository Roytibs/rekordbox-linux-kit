# rekordbox-linux-kit

*[English version](README.en.md)*

Kit d'installation de **rekordbox 7** sur **Arch Linux et dérivées** (CachyOS, Manjaro, EndeavourOS), avec une **Pioneer DDJ-400**.

Le kit installe une version de Wine corrigée pour rekordbox, en s'appuyant sur le projet [MrNorm/rekordbox-wine](https://github.com/MrNorm/rekordbox-wine). Il ajoute ensuite les réglages qui manquent pour un usage confortable. rekordbox n'est **pas** inclus : c'est un logiciel propriétaire, téléchargé depuis rekordbox.com pendant l'installation. Vous vous connectez avec votre propre compte AlphaTheta.

![rekordbox 7.3 sous CachyOS avec ce kit](docs/screenshot.png)

*rekordbox 7.3.0 sous CachyOS, installé avec ce kit (mise à l'échelle 125 %).*

## Installation

```bash
git clone https://github.com/Roytibs/rekordbox-linux-kit.git
cd rekordbox-linux-kit
./install.sh
```

Le script demande votre mot de passe `sudo` quand il en a besoin : pour installer les paquets, le paquet compilé et les réglages des modules. Ne le lancez pas en root. La compilation prend de 10 à 60 minutes selon le processeur.

| Option | Effet |
|---|---|
| `--installer FICHIER` | installe ce zip ou exe de rekordbox au lieu de télécharger le dernier |
| `--dpi N` | mise à l'échelle : 96 = 100 %, 120 = 125 % (par défaut), 144 = 150 % |
| `--skip-build` | ne recompile pas si un paquet rekordbox-wine est déjà installé |
| `--rebuild` | force la recompilation |
| `-y` | ne pose aucune question |

Ensuite, lancez **rekordbox (Wine)** depuis le menu des applications, ou tapez `rekordbox-wine`.

## Ce que fait le kit

1. **Paquet `rekordbox-wine`**
   - Il est compilé depuis le dépôt amont, **épinglé sur un commit relu** (`UPSTREAM_COMMIT` dans `kit.conf`).
   - Il contient son propre Wine 11.18 (wine-staging), avec dix correctifs indispensables : affichage qui ne se fige plus, audio et MIDI de la DDJ-400, menus, export USB.
   - Le Wine du système n'est ni utilisé ni modifié.
2. **Réglages système pour le contrôleur**
   - Il retire le module `snd_seq_dummy` (« Midi Through ») s'il est chargé. Sinon, rekordbox se connecte à ce port virtuel au lieu de la DDJ-400.
   - Il charge `ntsync` et recharge les règles udev.
3. **rekordbox**, téléchargé et installé dans `~/.local/share/rekordbox-wine/prefix`.
4. **`tweaks.sh`**, les réglages du préfixe, relançable à tout moment :
   - **Polices Microsoft** (Arial, Verdana, Tahoma). Sans Arial, les BPM et les temps des platines s'affichent tronqués (« 128.... »).
   - **Mise à l'échelle** (`HKCU\Control Panel\Desktop\LogPixels`). La clé `HKCU\Software\Wine\Fonts\LogPixels` est volontairement retirée : elle agrandit le texte une seconde fois, et il déborde de ses cases.
   - **Icône** extraite de `rekordbox.exe`, avec une entrée de menu utilisateur. Le paquet n'en fournit pas.

## Commandes utiles

```bash
./tweaks.sh --dpi 144        # changer la mise à l'échelle (rekordbox fermé)
./tweaks.sh --icon           # refaire l'icône après une mise à jour de rekordbox
rekordbox-wine --check       # diagnostic complet
./uninstall.sh               # retirer le paquet et les réglages (garde vos données)
./uninstall.sh --purge       # tout supprimer, y compris le préfixe et vos données rekordbox
```

## À savoir

- **Fermez rekordbox avant `tweaks.sh`.** winetricks attend que tous les programmes Wine du préfixe soient arrêtés.
- **Deux avertissements normaux dans `rekordbox-wine --check`.** Ils concernent `ntsync` et la règle udev absents de `/etc`. Le paquet les installe dans `/usr/lib`, c'est correct.
- **Contrôleur non reconnu ?** Débranchez puis rebranchez-le une fois. Si `snd_seq_dummy` n'a pas pu être retiré, redémarrez le PC.
- **Images par seconde.** rekordbox se limite lui-même à environ 60 images/s pendant la lecture et 30 au repos, quelle que soit la fréquence de l'écran. Ce n'est pas une limite de Wine : mesuré sur un écran à 180 Hz, Wine fournissait bien 180 Hz.
- **Export USB.** L'export fonctionne, mais aucune clé exportée sous Wine n'a été confirmée sur une vraie CDJ par le projet amont. **Testez votre clé avant une soirée.** Formatez-la en FAT32, et démontez-la proprement avant de la retirer.
- **Versions de rekordbox.** Le projet amont a validé les versions 7.2.17 et 7.2.18. La 7.3.0 fonctionne chez nous, avec la DDJ-400 reconnue.
- **Mettre à jour le Wine corrigé.** Relisez le diff amont, changez `UPSTREAM_COMMIT` dans `kit.conf`, puis lancez `./install.sh --rebuild`.

## Licence

Scripts du kit : MIT. Les correctifs Wine appartiennent au projet amont (LGPL-2.1+), et le kit ne les redistribue pas : il les compile depuis leur source. rekordbox est une marque d'AlphaTheta, et ce kit n'est pas affilié à AlphaTheta ni à Pioneer DJ.
