FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends mariadb-server && rm -rf /var/lib/apt/lists/*
COPY conf/50-server.conf /etc/mysql/mariadb.conf.d/99-stack.cnf
COPY --chmod=755 tools/setup_mariadb.sh /entrypoint
ENTRYPOINT ["/entrypoint"]
