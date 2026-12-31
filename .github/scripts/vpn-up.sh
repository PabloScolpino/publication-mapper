#!/usr/bin/env bash
# Connects a GitHub-hosted runner to the homelab over WireGuard. The tunnel carries traffic
# to the cluster API only: AllowedIPs is taken from the kubeconfig, whatever the client
# config says.
#
# Reads from the environment: WIREGUARD_CONFIG (the client's config file, whole) and
# KUBECONFIG_CONTENT. This repository's logs are public, so no address is printed.
set -euo pipefail

for name in WIREGUARD_CONFIG KUBECONFIG_CONTENT; do
  if [[ -z "${!name:-}" ]]; then
    echo "::error::$name is empty: is the secret set in this environment?"
    exit 1
  fi
done

api=$(sed -nE 's#^[[:space:]]*server:[[:space:]]*"?https://([0-9.]+):([0-9]+)/?"?[[:space:]]*$#\1 \2#p' <<< "$KUBECONFIG_CONTENT" | sort -u)
if [[ ! "$api" =~ ^[0-9.]+\ [0-9]+$ ]]; then
  echo "::error::KUBECONFIG must name exactly one server, as https://<IPv4 address>:<port>"
  exit 1
fi
read -r host port <<< "$api"
echo "::add-mask::$host"

if ! command -v wg-quick > /dev/null; then
  sudo apt-get update -qq
  sudo apt-get install -y -qq --no-install-recommends wireguard-tools > /dev/null
fi

# DNS goes too: the runner keeps its own.
sudo install -d -m 700 /etc/wireguard
tr -d '\r' <<< "$WIREGUARD_CONFIG" \
  | sed -E "/^[[:space:]]*DNS[[:space:]]*=/Id; s#^[[:space:]]*AllowedIPs[[:space:]]*=.*#AllowedIPs = $host/32#I" \
  | sudo install -m 600 /dev/stdin /etc/wireguard/homelab.conf

if ! sudo wg-quick up homelab > /dev/null 2>&1; then
  echo "::error::WireGuard did not start: check WIREGUARD_CONFIG"
  exit 1
fi

for _ in 1 2 3 4 5 6; do
  if timeout 5 bash -c "exec 3<> /dev/tcp/$host/$port" 2> /dev/null; then
    echo "The cluster API answers over the VPN."
    exit 0
  fi
  sleep 2
done
echo "::error::No answer from the cluster API over the VPN: check the VPN client and the firewall rule"
exit 1
