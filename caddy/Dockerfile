# Caddy with the Cloudflare DNS module, so certificates are obtained and renewed
# through the Cloudflare API (ACME DNS-01 challenge).
FROM caddy:2-builder AS builder
RUN xcaddy build --with github.com/caddy-dns/cloudflare

FROM caddy:2-alpine
COPY --from=builder /usr/bin/caddy /usr/bin/caddy
