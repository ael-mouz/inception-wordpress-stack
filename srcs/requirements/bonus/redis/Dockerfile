FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends redis-server && rm -rf /var/lib/apt/lists/*
COPY --chmod=755 tools/setup_redis.sh /entrypoint
ENTRYPOINT ["/entrypoint"]
