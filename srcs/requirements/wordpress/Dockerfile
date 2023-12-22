FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl php8.2-fpm php8.2-mysql php8.2-redis php8.2-curl php8.2-mbstring php8.2-xml php8.2-gd default-mysql-client && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://github.com/wp-cli/wp-cli/releases/download/v2.12.0/wp-cli-2.12.0.phar -o /usr/local/bin/wp && chmod 755 /usr/local/bin/wp && mkdir -p /run/php
COPY conf/www.conf /etc/php/8.2/fpm/pool.d/www.conf
WORKDIR /var/www/html
COPY --chmod=755 tools/setup_wordpress.sh /entrypoint
ENTRYPOINT ["/entrypoint"]
