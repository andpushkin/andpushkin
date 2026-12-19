# andpushkin.com

Docker-based websites on `andpushkin.com`, deployed by GitHub Actions.

| Site | Folder | What it is |
|---|---|---|
| https://andpushkin.com | `sites/home` | List of my websites (static, nginx) |
| https://me.andpushkin.com | `sites/me` | Profile page built from GitHub API data + LinkedIn data in `profile.yaml` |
| https://timecostmore.andpushkin.com | timecostmore repo, `deploy/andpushkin` | Sieve web app (Flutter web, nginx) |
| https://timecostmorebackend.andpushkin.com | timecostmore repo, `deploy/andpushkin` | Sieve backend (Rust API) with its Matrix hub and WhatsApp bridge |

The timecostmore containers are deployed by that repo's CI into `~/timecostmore` on the server (its own compose
project). They join this project's network `andpushkin_default`, where Caddy reaches them as `timecostmore-web`
and `timecostmore-backend`; only the two routes in `caddy/Caddyfile` live here.

Caddy (`caddy/Caddyfile`) sits in front of every site. DNS is on Cloudflare:
`andpushkin.com` and `*.andpushkin.com` are **proxied** A records to the server
(Cloudflare SSL mode must be *Full (strict)*: Caddy redirects HTTP to HTTPS, so
*Flexible* would loop). `ssh.andpushkin.com` is **DNS only** and is the name to use
for SSH, since the proxy only carries HTTP(S).

## SSL certificates

- Let's Encrypt certificates for `andpushkin.com` and `*.andpushkin.com` (wildcard),
  obtained with the ACME DNS-01 challenge through the Cloudflare API.
- `caddy/Dockerfile` builds Caddy with the `caddy-dns/cloudflare` module;
  `caddy/Caddyfile` sets `acme_dns cloudflare {env.CLOUDFLARE_API_TOKEN}`.
- **Renewal is automatic**: Caddy checks certificates continuously and renews them
  about 30 days before they expire, with no cron job. Certificates live in the
  `caddy_data` Docker volume, so they survive restarts and redeploys.
- The token (Cloudflare API token with *Zone → DNS → Edit* on `andpushkin.com`) is the
  `CLOUDFLARE_API_TOKEN` repository secret. The deploy workflow writes it to
  `~/andpushkin/.env` (mode 600) on the server; it is never committed.
- Check certificates: `ssh ubuntu@ssh.andpushkin.com 'sh -s' < scripts/cert-status.sh`
  (also runs after every deploy). Caddy logs: `docker logs andpushkin-caddy-1`.
- New token: update the secret (`gh secret set CLOUDFLARE_API_TOKEN`) and rerun the
  Deploy workflow.

## Build and deploy

Everything is built on GitHub; the server only receives images and runs them.
`.github/workflows/deploy.yml` runs on every push and pull request, on every push to
`main` deploys, and once a day at 04:00 UTC rebuilds `me` (fresh GitHub data) and checks
certificates:

1. **build** (GitHub runner): validates the compose file and Caddyfile, and builds the
   `andpushkin-caddy`, `andpushkin-home` and `andpushkin-me` images with Docker layer
   caching. On `main` it exports them as a workflow artifact.
2. **deploy** (`main` only): rsyncs the config files to `~/andpushkin`, writes `.env`,
   uploads only the images whose ID differs from the server's (`docker save | ssh docker
   load`), runs `docker compose up -d --no-build`, reloads Caddy, checks certificates
   (fails if any expires within 20 days, so GitHub emails you), and curls both sites.

Build settings:

- Caddy is compiled for **x86-64-v3** (`GOAMD64=v3`: AVX2, BMI2, FMA; the server's
  AMD EPYC 7551 supports it), stripped (`-ldflags '-s -w'`, `-trimpath`), without unused
  storage backends. Go has no LTO switch; its linker already drops unused code across
  the whole program.
- Memory: Caddy runs with `GOMEMLIMIT=64MiB` and `GOGC=50` under a 128 MB container
  limit; the nginx sites run one worker each under a 32 MB limit.

Repository secrets used by the workflow:

| Secret | Value |
|---|---|
| `SSH_HOST` | `ssh.andpushkin.com` (DNS only: Cloudflare proxy does not pass SSH) |
| `SSH_USER` | `ubuntu` |
| `SSH_PRIVATE_KEY` | private key of a deploy-only key (its public key is in the server's `~/.ssh/authorized_keys`, comment `github-actions-deploy@andpushkin`) |
| `SSH_KNOWN_HOSTS` | `ssh-keyscan -t ed25519 ssh.andpushkin.com` output |
| `CLOUDFLARE_API_TOKEN` | Cloudflare API token for the DNS challenge (see above) |

To run a deploy by hand: Actions → Build and deploy → Run workflow.

## Server (one time)

```sh
ssh ubuntu@ssh.andpushkin.com 'sh -s' < scripts/server-setup.sh
```

Installs the Docker Compose plugin and rsync, and opens ports 80/443 in the host
firewall. Certificates do not need port 80 (DNS challenge), but visitors need 443:
on Oracle Cloud, also add ingress rules for TCP 80 and TCP 443 (and UDP 443
for HTTP/3) from `0.0.0.0/0` to the instance's VCN security list.

## Editing

- **Add a site**: create `sites/<name>/` with a `Dockerfile` that serves on port 80,
  add a service to `docker-compose.yml`, a `@name host ...` + `handle` pair inside the
  `*.andpushkin.com` block of `caddy/Caddyfile` (the wildcard certificate already
  covers it), and an `<li>` to `sites/home/public/index.html`.
- **Update LinkedIn info**: edit `sites/me/profile.yaml`. LinkedIn has no public API,
  so experience, education and skills live in that file.
- **Search engines**: each site serves `robots.txt` and `sitemap.xml`;
  `andpushkin.com/sitemap_index.xml` lists both sitemaps (submit that one in Google
  Search Console / Bing Webmaster Tools). The `me` sitemap is generated by `build.py`,
  with `lastmod` set to the latest GitHub push. When adding a public site, add its URL
  to `sites/home/public/sitemap.xml` or its own sitemap to `sitemap_index.xml`.
- **Preview `me` locally**:
  ```sh
  pip install jinja2 pyyaml
  python sites/me/build.py /tmp/me && xdg-open /tmp/me/index.html
  ```

## License

[GNU Affero General Public License v3.0](LICENSE) (AGPL-3.0).
