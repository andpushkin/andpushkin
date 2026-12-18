# andpushkin.com

Docker-based websites on `andpushkin.com`, deployed by GitHub Actions.

| Site | Folder | What it is |
|---|---|---|
| https://andpushkin.com | `sites/home` | List of my websites (static, nginx) |
| https://me.andpushkin.com | `sites/me` | Profile page built from GitHub API data + LinkedIn data in `profile.yaml` |

Caddy (`caddy/Caddyfile`) sits in front of every site and gets HTTPS certificates
from Let's Encrypt automatically. DNS: `*.andpushkin.com` and `andpushkin.com` are A
records to the server.

## Deploy

Every push to `main` (and once a day at 04:00 UTC, to refresh the GitHub data) runs
`.github/workflows/deploy.yml`:

1. **check**: validates the compose file and the Caddyfile, and renders the `me` site.
2. **deploy**: rsyncs the repo to `~/andpushkin` on the server and runs
   `docker compose up -d --build`, then curls both sites.

Repository secrets used by the workflow:

| Secret | Value |
|---|---|
| `SSH_HOST` | `andpushkin.com` |
| `SSH_USER` | `ubuntu` |
| `SSH_PRIVATE_KEY` | private key of a deploy-only key (its public key is in the server's `~/.ssh/authorized_keys`, comment `github-actions-deploy@andpushkin`) |
| `SSH_KNOWN_HOSTS` | `ssh-keyscan -t ed25519 andpushkin.com` output |

To run a deploy by hand: Actions → Deploy → Run workflow.

## Server (one time)

```sh
ssh ubuntu@andpushkin.com 'sh -s' < scripts/server-setup.sh
```

Installs the Docker Compose plugin and rsync, and opens ports 80/443 in the host
firewall. On Oracle Cloud, also add ingress rules for TCP 80 and TCP 443 (and UDP 443
for HTTP/3) from `0.0.0.0/0` to the instance's VCN security list.

## Editing

- **Add a site**: create `sites/<name>/` with a `Dockerfile` that serves on port 80,
  add a service to `docker-compose.yml`, a block to `caddy/Caddyfile`, and an `<li>`
  to `sites/home/public/index.html`.
- **Update LinkedIn info**: edit `sites/me/profile.yaml`. LinkedIn has no public API,
  so experience, education and skills live in that file.
- **Preview `me` locally**:
  ```sh
  pip install jinja2 pyyaml
  python sites/me/build.py /tmp/me && xdg-open /tmp/me/index.html
  ```
