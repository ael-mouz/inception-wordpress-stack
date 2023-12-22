FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends busybox && rm -rf /var/lib/apt/lists/*
COPY site /site
COPY --chmod=755 tools/setup_website.sh /entrypoint
ENTRYPOINT ["/entrypoint"]
