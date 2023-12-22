FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends nginx openssl && rm -rf /var/lib/apt/lists/*
COPY conf/nginx.conf /etc/nginx/nginx.conf
COPY --chmod=755 tools/setup_nginx.sh /entrypoint
ENTRYPOINT ["/entrypoint"]
