#!/usr/bin/env bash
# Simule un joueur moyen et affiche le temps jusqu'à chaque rebirth.
# Usage : ./jeux/squish-or-splat/outils/simulation.sh
set -e
cd "$(dirname "$0")"
luau simulation.luau
