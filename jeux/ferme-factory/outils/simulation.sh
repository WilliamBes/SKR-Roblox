#!/usr/bin/env bash
# Simule un joueur moyen et affiche le temps jusqu'à chaque jalon.
# Usage : ./jeux/ferme-factory/outils/simulation.sh [complet]
#   complet : continue jusqu'à ce que toutes les améliorations et tous les véhicules soient achetés
set -e
cd "$(dirname "$0")"
luau simulation.luau -a "$@"
