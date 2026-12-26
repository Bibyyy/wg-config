#!/usr/bin/env bash
# Send our public IP to DuckDNS, run by cron (see README)

set -euo pipefail    # stop at the first error
cd "$(dirname "$0")" # work from the script's folder
source ./.env

# With an empty "ip=", DuckDNS detects the IP by itself. Prints OK or KO
curl -fsS "https://www.duckdns.org/update?domains=$DUCKDNS_DOMAIN&token=$DUCKDNS_TOKEN&ip="
echo
