#!/usr/bin/env bash
# Livre la branche courante : vérification, fusion dans main (--no-ff), puis push.
# S'arrête à la première erreur. Tout doit être commité avant.
#
# Usage : ./outils/livrer.sh
set -u
cd "$(dirname "$0")/.."

echec() {
	echo "ÉCHEC : $1"
	exit 1
}

BRANCHE=$(git rev-parse --abbrev-ref HEAD) || echec "pas de dépôt git"
TYPE=${BRANCHE%%/*}
case "$BRANCHE" in
feat/* | fix/* | docs/* | chore/*) ;;
*) echec "branche « $BRANCHE » : attendu feat/…, fix/…, docs/… ou chore/…" ;;
esac

if [ -n "$(git status --porcelain)" ]; then
	git status --short
	echec "des changements ne sont pas commités"
fi

./outils/verifier.sh || echec "verifier.sh, rien n'a été fusionné"

git checkout -q main || echec "impossible de passer sur main"
if ! git merge --no-ff -q "$BRANCHE" -m "$TYPE: fusionne $BRANCHE"; then
	git merge --abort 2>/dev/null
	git checkout -q "$BRANCHE"
	echec "conflit de fusion, fusion annulée"
fi
git push -q || echec "push refusé : la fusion est faite en local sur main"

echo "OK : $BRANCHE fusionnée dans main et poussée"
