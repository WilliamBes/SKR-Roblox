#!/usr/bin/env bash
# Simule l'économie du jeu et affiche le temps entre deux rebirths.
# Usage : ./outils/simulation.sh [nombre de rebirths] [part de météores ramassés entre 0 et 1] [budget d'œufs]
# Budget d'œufs : part du prix de chaque rebirth dépensée en œufs (0.5 par défaut, 0 = sans familiers).
# Il faut le programme « luau » : https://github.com/luau-lang/luau/releases
set -e
cd "$(dirname "$0")"
TMP="$(mktemp --suffix=.luau)"
{
  echo "local COUNT, RATIO, BUDGET = '${1:-10}', '${2:-0.7}', '${3:-0.5}'"
  # Roblox n'existe pas ici : on fournit un faux Enum pour que Config se charge
  echo "local Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function() return 0 end }) end })"
  # Config sans les couleurs Roblox (inutiles ici)
  sed -e 's/Color3\.fromRGB([^)]*)/0/g' ../src/shared/Config.luau | sed '$d'
  sed '$d' ../src/shared/Regles.luau
  cat simulation.luau
} > "$TMP"
luau "$TMP"
rm -f "$TMP"
