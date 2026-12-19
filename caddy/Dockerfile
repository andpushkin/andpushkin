# Caddy with the Cloudflare DNS module, so certificates are obtained and renewed
# through the Cloudflare API (ACME DNS-01 challenge).
FROM caddy:2-builder AS builder
# Target x86-64-v3 (AVX2, BMI2, FMA, MOVBE): the server's AMD EPYC 7551 supports it,
# and a v3 binary refuses to start on older CPUs. Go has no LTO switch: its linker
# already removes unused code across the whole program; -s -w drop the symbol
# table and debug info, and the tags leave out unused storage backends.
ENV GOAMD64=v3 CGO_ENABLED=0 \
    XCADDY_GO_BUILD_FLAGS="-trimpath -ldflags='-s -w' -tags=nobadger,nomysql,nopgx"
RUN xcaddy build --with github.com/caddy-dns/cloudflare

FROM caddy:2-alpine
COPY --from=builder /usr/bin/caddy /usr/bin/caddy
