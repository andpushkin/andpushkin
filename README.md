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

## Deploy

Every push to `main` (and once a day at 04:00 UTC, to refresh the GitHub data) runs
`.github/workflows/deploy.yml`:

1. **check**: validates the compose file and the Caddyfile, and renders the `me` site.
2. **deploy**: rsyncs the repo to `~/andpushkin` on the server, writes `.env`, ships
   the Caddy image (compiled on the runner, since the 1 GB server is too slow for it;
   only when `caddy/Dockerfile` changes), builds the site images on the server, runs
   `docker compose up -d`, reloads Caddy, prints certificate status, and curls both sites.

Repository secrets used by the workflow:

| Secret | Value |
|---|---|
| `SSH_HOST` | `ssh.andpushkin.com` (DNS only: Cloudflare proxy does not pass SSH) |
| `SSH_USER` | `ubuntu` |
| `SSH_PRIVATE_KEY` | private key of a deploy-only key (its public key is in the server's `~/.ssh/authorized_keys`, comment `github-actions-deploy@andpushkin`) |
| `SSH_KNOWN_HOSTS` | `ssh-keyscan -t ed25519 ssh.andpushkin.com` output |
| `CLOUDFLARE_API_TOKEN` | Cloudflare API token for the DNS challenge (see above) |

To run a deploy by hand: Actions → Deploy → Run workflow.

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
- **Preview `me` locally**:
  ```sh
  pip install jinja2 pyyaml
  python sites/me/build.py /tmp/me && xdg-open /tmp/me/index.html
  ```
