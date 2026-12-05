#!/usr/bin/env bash
# Ouvre la PR de livraison d'un environnement : commit du seul deploy/<app>/<env>/kustomization.yaml (déjà modifié
# par image.sh) sur la branche livraison/<app>-<env>-<tag>, PR « <env>: <app> <tag> », puis ferme les PR de livraison
# plus anciennes du même environnement (remplacees.sh). Imprime l'URL de la PR ; l'écrit aussi dans $GITHUB_OUTPUT
# (url=…) quand il existe. Utilise gh et git (GH_TOKEN, DEPOT = propriétaire/dépôt).
#   pr.sh <app> <env> <corps de la PR>
set -euo pipefail
app="$1" env="$2" corps="$3"
fichier="deploy/$app/$env/kustomization.yaml"
read -r nom tag digest < <(.github/scripts/image.sh lire "$fichier")
branche="livraison/$app-$env-$tag"
git config user.name "livraison-homelab[bot]"
git config user.email "livraison-homelab@users.noreply.github.com"
git switch -q -c "$branche"
git commit -qm "$env: $app $tag" -- "$fichier" # ce seul fichier, rien d'autre du runner
git push -q "https://x-access-token:${GH_TOKEN}@github.com/$DEPOT.git" "HEAD:refs/heads/$branche"
url="$(gh pr create --head "$branche" --base main --title "$env: $app $tag" --body "Image : \`$nom:$tag@$digest\`.

$corps")"
echo "PR : $url" >&2
.github/scripts/remplacees.sh "livraison/$app-$env-" "$branche" "$url" >&2
[ -z "${GITHUB_OUTPUT:-}" ] || echo "url=$url" >>"$GITHUB_OUTPUT"
echo "$url"
