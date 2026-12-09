#!/usr/bin/env bash
# Démarre une tâche : récupère les derniers changements de main sur GitHub,
# puis crée la branche de la tâche à partir de main à jour.
# À lancer avant chaque feature ou fix, jamais de branche créée à la main.
#
# Usage : ./outils/demarrer.sh feat/nom-court      (ou fix/… docs/… chore/…)
set -u
cd "$(dirname "$0")/.."

echec() {
	echo "ÉCHEC : $1"
	exit 1
}

[ $# -eq 1 ] || echec "usage : ./outils/demarrer.sh feat/nom-court"
NOUVELLE=$1
case "$NOUVELLE" in
feat/* | fix/* | docs/* | chore/*) ;;
*) echec "branche « $NOUVELLE » : attendu feat/…, fix/…, docs/… ou chore/…" ;;
esac
git check-ref-format --branch "$NOUVELLE" >/dev/null 2>&1 || echec "« $NOUVELLE » n'est pas un nom de branche valide"
if git show-ref --verify --quiet "refs/heads/$NOUVELLE"; then
	echec "la branche « $NOUVELLE » existe déjà : choisir un autre nom (ou reprendre l'ancienne avec git checkout)"
fi

if git rev-parse -q --verify MERGE_HEAD >/dev/null; then
	echec "une fusion est en cours : la terminer d'abord (voir « Conflits » dans CLAUDE.md)"
fi
if [ -n "$(git status --porcelain)" ]; then
	git status --short
	echec "du travail n'est pas commité : le commiter sur sa branche (ou le mettre de côté avec git stash) avant de commencer"
fi

# Mise à jour de main depuis GitHub (avance rapide seulement : jamais de réécriture).
git fetch -q origin || echec "GitHub est injoignable (connexion ?) : impossible de récupérer les derniers changements"
COURANTE=$(git rev-parse --abbrev-ref HEAD)
if [ "$COURANTE" = "main" ]; then
	git merge -q --ff-only origin/main || echec "main local a des commits que GitHub n'a pas : ne rien forcer, demander à l'utilisateur"
else
	git fetch -q origin main:main || echec "main local a des commits que GitHub n'a pas : ne rien forcer, demander à l'utilisateur"
fi

git checkout -q -b "$NOUVELLE" main || echec "impossible de créer la branche $NOUVELLE"
echo "OK : main à jour ($(git rev-parse --short main)), branche $NOUVELLE créée"
