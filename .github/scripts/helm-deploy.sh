#!/usr/bin/env bash
# Installs or upgrades both releases, publicationmapper-db and then publicationmapper, in
# one environment.
#
# Usage: helm-deploy.sh <staging|production>
#
# Reads from the environment: KUBECONFIG_CONTENT, DIGEST, INGRESS_HOST (empty: no public
# address), POSTGRES_PASSWORD and the names in `settings` below.
#
# Secrets reach Helm through files only, never on a command line. The files live in a
# private directory that goes away with the script.
set -euo pipefail

environment=$1
settings=(SECRET_KEY_BASE CLOUDINARY_NAME CLOUDINARY_API_KEY CLOUDINARY_API_SECRET
  FACEBOOK_APP_ID FACEBOOK_APP_SECRET GOOGLE_API_KEY)

for name in KUBECONFIG_CONTENT DIGEST POSTGRES_PASSWORD "${settings[@]}"; do
  if [[ -z "${!name:-}" ]]; then
    echo "::error::$name is empty: is it set in the $environment environment?"
    exit 1
  fi
done

umask 077
dir=$(mktemp -d "${RUNNER_TEMP:-/tmp}/deploy.XXXXXX")
trap 'rm -rf "$dir"' EXIT

printf '%s\n' "$KUBECONFIG_CONTENT" > "$dir/kubeconfig"
printf '%s' "$POSTGRES_PASSWORD" > "$dir/POSTGRES_PASSWORD"
files=()
for name in "${settings[@]}"; do
  printf '%s' "${!name}" > "$dir/$name"
  files+=(--set-file "secrets.$name=$dir/$name")
done

deploy() {
  helm --kubeconfig "$dir/kubeconfig" --kube-context "$environment-context" -n "publicationmapper-$environment" \
    upgrade --install --wait --timeout 10m "$@"
}

deploy publicationmapper-db ./deployment/publicationmapper-db \
  --set-file "auth.password=$dir/POSTGRES_PASSWORD"

deploy publicationmapper ./deployment/publicationmapper \
  --set "image.digest=$DIGEST" \
  --set "ingress.host=${INGRESS_HOST:-}" \
  "${files[@]}"
