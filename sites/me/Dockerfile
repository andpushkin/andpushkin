# Stage 1: fetch GitHub data and render static HTML
FROM python:3.13-alpine AS build
WORKDIR /src
RUN pip install --no-cache-dir jinja2==3.1.* pyyaml==6.0.*
COPY . .
# Changes every build so GitHub data is always re-fetched (never cached).
ARG CACHE_BUST=0
RUN python build.py /out

# Stage 2: serve it
FROM nginx:1.27-alpine
COPY --from=build /out/ /usr/share/nginx/html/
