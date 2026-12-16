#!/usr/bin/env bash
# Livre la branche courante : récupère main, l'intègre à la branche (conflits possibles),
# vérifie, fusionne dans main en UN SEUL commit (squash), puis pousse.
# S'arrête à la première erreur. Tout doit être commité avant.
# Code de sortie 2 : conflits à résoudre (voir « Conflits » dans CLAUDE.md), puis relancer.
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

if git rev-parse -q --verify MERGE_HEAD >/dev/null; then
	RESTANTS=$(git diff --name-only --diff-filter=U)
	if [ -n "$RESTANTS" ]; then
		echo "$RESTANTS" | sed 's/^/  conflit : /'
		echec "des conflits ne sont pas résolus (voir « Conflits » dans CLAUDE.md)"
	fi
	echec "la fusion avec main est résolue mais pas terminée : git commit --no-edit, puis relancer"
fi
if [ -n "$(git status --porcelain)" ]; then
	git status --short
	echec "des changements ne sont pas commités"
fi

# 1. Récupérer main depuis GitHub (avance rapide seulement : jamais de réécriture).
git fetch -q origin || echec "GitHub est injoignable (connexion ?) : rien n'a été fusionné"
git fetch -q origin main:main || echec "main local a des commits que GitHub n'a pas : ne rien forcer, demander à l'utilisateur"

# 2. Intégrer main dans la branche : les conflits se règlent ici, pas sur main.
if ! git merge -q -m "chore: intègre main dans $BRANCHE" main; then
	CONFLITS=$(git diff --name-only --diff-filter=U)
	if [ -n "$CONFLITS" ]; then
		echo "CONFLITS : main contient des changements qui touchent les mêmes lignes que cette branche."
		echo "$CONFLITS" | sed 's/^/  conflit : /'
		echo "À faire : résoudre chaque fichier (voir « Conflits » dans CLAUDE.md), git add, git commit --no-edit, puis relancer ./outils/livrer.sh"
		exit 2
	fi
	git merge --abort 2>/dev/null
	echec "impossible d'intégrer main dans la branche, fusion annulée"
fi

# 3. Vérifier le résultat de l'intégration.
./outils/verifier.sh || echec "verifier.sh, rien n'a été fusionné"

# 4. Fusionner dans main et pousser. Si le push est refusé (quelqu'un a poussé entre-temps),
# main local est remis comme avant : relancer livrer.sh intègre ces nouveautés.
AVANT=$(git rev-parse main)
git checkout -q main || echec "impossible de passer sur main"
# Un seul commit par tâche : le titre est celui du premier commit de la branche,
# les autres commits (hors intégrations de main) sont listés dans le détail.
TITRE=$(git log --no-merges --reverse --format=%s "main..$BRANCHE" | head -1)
[ -n "$TITRE" ] || TITRE="$TYPE: fusionne $BRANCHE"
DETAIL=$(git log --no-merges --reverse --format='- %s' "main..$BRANCHE" | tail -n +2)
if ! git merge --squash -q "$BRANCHE" || ! git commit -q -m "$TITRE" ${DETAIL:+-m "$DETAIL"}; then
	git reset -q --merge 2>/dev/null
	git checkout -q "$BRANCHE"
	echec "fusion dans main impossible, fusion annulée : relancer livrer.sh"
fi
if ! git push -q origin main; then
	git checkout -q "$BRANCHE"
	git branch -f main "$AVANT"
	echec "push refusé (changements arrivés entre-temps, ou GitHub injoignable) : main remis comme avant, relancer livrer.sh"
fi

echo "OK : $BRANCHE fusionnée dans main et poussée"
