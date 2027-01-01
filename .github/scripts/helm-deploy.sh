#!/usr/bin/env bash
# Installs or upgrades both releases, publicationmapper-db and then publicationmapper.
#
# The `helm_command` of nbcasts/vpn-k8s-helm-deploy, which connects the VPN, sets the
# kubeconfig and runs this in deployment/ with two arguments of its own:
#
#   helm-deploy.sh --set image.digest=<sha256:...> --namespace=<namespace>
#
# Reads from the environment: INGRESS_HOST (empty: no public address), POSTGRES_PASSWORD
# and the names in `settings` below. Secrets reach Helm through files only, never on a
# command line. The files live in a private directory that goes away with the script.
set -euo pipefail

if [[ $# -ne 3 || "$1" != --set || ! "$2" =~ ^image\.digest=sha256:[0-9a-f]{64}$ || "$3" != --namespace=?* ]]; then
  echo "::error::Expected --set image.digest=<digest> --namespace=<namespace>"
  exit 1
fi
digest=$2
namespace=$3

settings=(SECRET_KEY_BASE CLOUDINARY_NAME CLOUDINARY_API_KEY CLOUDINARY_API_SECRET
  FACEBOOK_APP_ID FACEBOOK_APP_SECRET GOOGLE_API_KEY)

for name in POSTGRES_PASSWORD "${settings[@]}"; do
  if [[ -z "${!name:-}" ]]; then
    echo "::error::$name is empty: is it set in this GitHub environment?"
    exit 1
  fi
done

umask 077
dir=$(mktemp -d "${RUNNER_TEMP:-/tmp}/deploy.XXXXXX")
trap 'rm -rf "$dir"' EXIT

printf '%s' "$POSTGRES_PASSWORD" > "$dir/POSTGRES_PASSWORD"
files=()
for name in "${settings[@]}"; do
  printf '%s' "${!name}" > "$dir/$name"
  files+=(--set-file "secrets.$name=$dir/$name")
done

deploy() {
  helm upgrade --install --wait --timeout 10m "$namespace" "$@"
}

deploy publicationmapper-db ./publicationmapper-db \
  --set-file "auth.password=$dir/POSTGRES_PASSWORD"

# The digest goes to the app only: the database chart pins its own image.
deploy publicationmapper ./publicationmapper \
  --set "$digest" \
  --set "ingress.host=${INGRESS_HOST:-}" \
  "${files[@]}"
