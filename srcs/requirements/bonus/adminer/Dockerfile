FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends adminer php8.2-fpm php8.2-mysql && rm -rf /var/lib/apt/lists/*
RUN mkdir -p /run/php
COPY adminer.css theme.php HYDRA-LICENSE /usr/share/adminer/
COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf
COPY --chmod=755 tools/setup_adminer.sh /entrypoint
ENTRYPOINT ["/entrypoint"]
