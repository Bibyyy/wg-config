#!/usr/bin/env bash
# Send our public IP to DuckDNS, run by cron (see README)

set -euo pipefail    # stop at the first error
cd "$(dirname "$0")" # work from the script's folder
source ./.env

if [ "$IP_VERSION" = 6 ]; then
  IPV6=$(curl -6 -fsS https://icanhazip.com)
  IP_PARAM="ipv6=$IPV6"
else
  # When left empty, DuckDNS detects the IPv4 by itself
  IP_PARAM="ip="
fi

# Prints OK or KO
curl -fsS "https://www.duckdns.org/update?domains=$DUCKDNS_DOMAIN&token=$DUCKDNS_TOKEN&$IP_PARAM"
echo
