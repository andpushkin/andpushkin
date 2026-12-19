# Stage 1: fetch GitHub data and render static HTML
FROM python:3.13-alpine AS build
WORKDIR /src
RUN pip install --no-cache-dir jinja2==3.1.* pyyaml==6.0.*
COPY . .
# Changes every build so GitHub data is always re-fetched (never cached).
ARG CACHE_BUST=0
# Optional GitHub token (raises the API rate limit), passed as a build secret so it
# never ends up in the image: docker build --secret id=github_token,env=GITHUB_TOKEN
RUN --mount=type=secret,id=github_token \
    GITHUB_TOKEN="$(cat /run/secrets/github_token 2>/dev/null)" python build.py /out

# Stage 2: serve it
FROM nginx:1.27-alpine
# One worker is plenty for a static site and saves memory (default: one per CPU).
RUN sed -i 's/^worker_processes .*/worker_processes 1;/' /etc/nginx/nginx.conf
COPY --from=build /out/ /usr/share/nginx/html/
