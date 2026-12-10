#!/bin/bash
# Usage : bash rendu.sh <langue> [numéros...]
cd "$(dirname "$0")"
EDGE="/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
L=$1; shift; NUM=${@:-1 2 3 4 5 6}
noms=(x 1_pickaxe_1_vs_1000000 2_secret_pickaxe 3_giant_boss 4_noob_to_pro 5_new_update icon_512)
for n in $NUM; do
  taille="1920,1080"; [ $n = 6 ] && taille="512,512"
  "$EDGE" --headless=new --disable-gpu --allow-file-access-from-files --hide-scrollbars --force-device-scale-factor=1 \
    --window-size=$taille --virtual-time-budget=20000 --screenshot="$(pwd -W)/$L/${noms[$n]}.png" \
    "file:///$(pwd -W)/miniatures_cartoon.html?n=$n&lang=$L" >/dev/null 2>&1
done
