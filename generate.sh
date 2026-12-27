#!/usr/bin/env bash
# Run on the server to add a client, like ./generate.sh phone 10.0.0.2

set -euo pipefail    # stop at the first error
umask 077            # files we create are readable by us only
cd "$(dirname "$0")" # work from the script's folder

if [ $# -ne 2 ]; then
  echo "Usage: ./generate.sh <name> <ip>"
  exit 1
fi

# Load .env ("set -a" makes the variables visible to envsubst, used in step 4)
set -a
source ./.env

CLIENT_NAME=$1
CLIENT_IP=$2
# Same number in IPv6, so 10.0.0.2 also gets fd42:42:42::2
CLIENT_IP6="fd42:42:42::${CLIENT_IP##*.}"
ALLOWED_IPS="$CLIENT_IP/32,$CLIENT_IP6/128"
CLIENT_CONF="out/$CLIENT_NAME.conf"
SERVER_CONF="/etc/wireguard/$WG_INTERFACE.conf"

# 1. Check that the server config exists, and that the name and IP are free
if ! sudo test -f "$SERVER_CONF"; then
  echo "$SERVER_CONF not found"
  exit 1
fi
if [ -e "$CLIENT_CONF" ]; then
  echo "$CLIENT_CONF already exists"
  exit 1
fi
if sudo grep -qF "$CLIENT_IP/32" "$SERVER_CONF"; then
  echo "$CLIENT_IP is already used"
  exit 1
fi

# 2. Create the client's keys (the public key is computed from the private one)
CLIENT_KEY=$(wg genkey)
CLIENT_PUBLIC_KEY=$(echo "$CLIENT_KEY" | wg pubkey)

# 3. Add the client to the server
# Add it to the running VPN, without a restart
sudo wg set "$WG_INTERFACE" peer "$CLIENT_PUBLIC_KEY" allowed-ips "$ALLOWED_IPS"
# Save it in the config file, to keep it after a reboot
echo "
# $CLIENT_NAME
[Peer]
PublicKey = $CLIENT_PUBLIC_KEY
AllowedIPs = $ALLOWED_IPS" | sudo tee -a "$SERVER_CONF" > /dev/null

# 4. Create the client config by replacing the ${...} in the template
mkdir -p out
envsubst < templates/client.conf > "$CLIENT_CONF"

# 5. Show the QR code
qrencode -t ansiutf8 < "$CLIENT_CONF"
echo "Client added. Scan the QR code or import $CLIENT_CONF"
