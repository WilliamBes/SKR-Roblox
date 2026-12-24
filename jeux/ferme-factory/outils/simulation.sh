#!/usr/bin/env bash
# Simule un joueur moyen et affiche le temps jusqu'à chaque jalon.
# Usage : ./jeux/ferme-factory/outils/simulation.sh [complet] [passes=sales,staff] [boosts=xp] [serveur=party]
#   complet : continue jusqu'à ce que toutes les améliorations et tous les véhicules soient achetés
#   passes, boosts, serveur : ces achats en Robux font effet toute la partie, pour juger leur prix
set -e
cd "$(dirname "$0")"
luau simulation.luau -a "$@"
