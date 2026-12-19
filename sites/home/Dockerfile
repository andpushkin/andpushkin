FROM nginx:1.27-alpine
# One worker is plenty for a static site and saves memory (default: one per CPU).
RUN sed -i 's/^worker_processes .*/worker_processes 1;/' /etc/nginx/nginx.conf
COPY public/ /usr/share/nginx/html/
