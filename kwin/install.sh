#!/bin/bash
# Three-finger Overview and Grid View for KDE Plasma 6 (Wayland). Run as your own user; no root needed.
#   ./kwin/install.sh          install and turn on
#   ./kwin/install.sh status   what is installed and running
#   ./kwin/install.sh remove   take it out again
#
# KWin registers Overview (4 fingers up) and Grid View (4 fingers down) in compiled code, with no setting.
# The effect "Three Finger Overview" is its own QML copy of Overview that listens for three-finger swipes
# and follows the fingers the way the stock one does. It is third-party code (GPL-2.0-or-later,
# github.com/microsoftruinseverything456/KDE-Three-Finger-Overview), downloaded at the commit below, which
# was read before it was pinned: QML only, no network, process or DBus calls. It copies Plasma 6.8.1's
# Overview screens, so a later Plasma may need a newer commit (change REV). Needs Plasma 6.8 or newer.
# Three-finger left/right already switches virtual desktops in KWin (up/down too, with more than one row).
set -euo pipefail
[ "$(id -u)" != 0 ] || { echo "run this as your own user, without sudo: KWin effects are per user"; exit 1; }
REPO=https://github.com/microsoftruinseverything456/KDE-Three-Finger-Overview
REV=1b5cdab2050c240f55d4035d218bd636e831ccf1
ID=threefingeroverview
for c in kpackagetool6 kwriteconfig6; do command -v $c >/dev/null || { echo "$c is needed (Plasma 6)"; exit 1; }; done
QD=$(command -v qdbus6 || command -v qdbus-qt6 || true)   # Fedora: qdbus-qt6
[ -n "$QD" ] || { echo "qdbus6 or qdbus-qt6 is needed (Fedora: qt6-qttools)"; exit 1; }
fx() { $QD org.kde.KWin /Effects org.kde.kwin.Effects."$@" 2>/dev/null || true; }

case "${1:-install}" in
  status)
    if kpackagetool6 --type=KWin/Effect --show $ID >/dev/null 2>&1; then echo "three-finger overview: installed"; else echo "three-finger overview: not installed"; fi
    echo "  running: $(fx isEffectLoaded $ID)";;
  remove)
    kwriteconfig6 --file kwinrc --group Plugins --key ${ID}Enabled false
    fx unloadEffect $ID >/dev/null
    $QD org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true
    kpackagetool6 --type=KWin/Effect --remove $ID || true;;
  install)
    command -v git >/dev/null || { echo "git is needed"; exit 1; }
    T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
    git init -q "$T/src"; git -C "$T/src" fetch -q --depth 1 $REPO $REV; git -C "$T/src" checkout -q FETCH_HEAD
    if kpackagetool6 --type=KWin/Effect --show $ID >/dev/null 2>&1; then
      kpackagetool6 --type=KWin/Effect --upgrade "$T/src/package"
    else kpackagetool6 --type=KWin/Effect --install "$T/src/package"; fi
    kwriteconfig6 --file kwinrc --group Plugins --key ${ID}Enabled true
    $QD org.kde.KWin /KWin org.kde.KWin.reconfigure 2>/dev/null || true
    fx unloadEffect $ID >/dev/null; fx loadEffect $ID >/dev/null
    if [ "$(fx isEffectLoaded $ID)" = true ]; then echo "Three-finger Overview is running: swipe three fingers up (Overview) or down (Grid View)."
    else echo "KWin finds a new effect only when it starts: log out and back in once."; fi;;
  *) sed -n '2,5p' "$0";;
esac
