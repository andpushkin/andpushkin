#!/bin/sh
# Print issuer and expiry of the certificate served for each host, and exit 1 if
# any is missing or expires within MIN_DAYS (default 20). Run on the server:
#   ssh ubuntu@ssh.andpushkin.com 'sh -s' < scripts/cert-status.sh          # 20 days
#   ssh ubuntu@ssh.andpushkin.com 'sh -s -- 30' < scripts/cert-status.sh    # 30 days
# CI runs it after every deploy, including the daily scheduled run; a failure there
# makes GitHub email you. Renewal itself is done by Caddy (see caddy/Caddyfile)
# about 30 days before expiry, so a warning means renewal has been failing.
MIN_DAYS=${1:-20}
status=0
for host in andpushkin.com www.andpushkin.com me.andpushkin.com timecostmore.andpushkin.com timecostmorebackend.andpushkin.com; do
  cert=$(echo | openssl s_client -connect 127.0.0.1:443 -servername "$host" 2>/dev/null \
    | openssl x509 2>/dev/null)
  if [ -z "$cert" ]; then
    printf '%-36s ERROR: no certificate\n' "$host"
    status=1
    continue
  fi
  info=$(echo "$cert" | openssl x509 -noout -subject -issuer -enddate | tr '\n' ' ')
  if echo "$cert" | openssl x509 -noout -checkend $((MIN_DAYS * 86400)) >/dev/null; then
    printf '%-36s OK    %s\n' "$host" "$info"
  else
    printf '%-36s ERROR: expires within %s days: %s\n' "$host" "$MIN_DAYS" "$info"
    status=1
  fi
done
if [ "$status" -ne 0 ]; then
  echo "Certificate problem. Check: docker logs andpushkin-caddy-1 (Cloudflare token valid?)"
fi
exit "$status"
