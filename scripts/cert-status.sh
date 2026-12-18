#!/bin/sh
# Print issuer and expiry of the certificate served for each host.
# Run on the server (CI runs it after every deploy):
#   ssh ubuntu@andpushkin.com 'sh -s' < scripts/cert-status.sh
# Renewal itself is done by Caddy (see caddy/Caddyfile); this only reports.
for host in andpushkin.com www.andpushkin.com me.andpushkin.com; do
  info=$(echo | openssl s_client -connect 127.0.0.1:443 -servername "$host" 2>/dev/null \
    | openssl x509 -noout -subject -issuer -enddate 2>/dev/null | tr '\n' ' ')
  printf '%-22s %s\n' "$host" "${info:-no certificate yet}"
done
