FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl php8.2-fpm php8.2-mysql php8.2-redis php8.2-curl php8.2-mbstring php8.2-xml php8.2-gd default-mysql-client && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://github.com/wp-cli/wp-cli/releases/download/v2.12.0/wp-cli-2.12.0.phar -o /usr/local/bin/wp && chmod 755 /usr/local/bin/wp && mkdir -p /run/php
WORKDIR /var/www/html
RUN wp --allow-root core download && curl -fsSL https://downloads.wordpress.org/plugin/redis-cache.3.1.1.zip -o /tmp/cache.zip && \
    php -r '(new PharData("/tmp/cache.zip"))->extractTo("wp-content/plugins");' && rm /tmp/cache.zip
RUN apt-get update && apt-get install -y --no-install-recommends nginx mariadb-server redis-server openssl && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://github.com/vrana/adminer/releases/download/v6.3.3/adminer-6.3.3-mysql-en.php -o /opt/adminer.php && \
    echo "3e25ecaf9acaa252760471893fa8dcfa0acf304b9d114d877c50f43a1554f5f5  /opt/adminer.php" | sha256sum -c -
# Hydra Dark by Niyko, pinned to the original project's theme.
RUN curl -fsSL https://raw.githubusercontent.com/Niyko/Hydra-Dark-Theme-for-Adminer/159dcd81a6c3fdfd1b2ae690e6f319d26f9a9f20/adminer.css -o /opt/adminer.css && \
    echo "89f625415164c25b4a134adbe40eda2f909772666768d63a51aa15f33b0da790  /opt/adminer.css" | sha256sum -c -
COPY HYDRA-LICENSE hydra-layout.css /opt/
RUN cat /opt/hydra-layout.css >> /opt/adminer.css
# The reader has no EVENT privilege. Disable event discovery in this pinned build.
RUN grep -Fq 'dump|event|indexes' /opt/adminer.php && \
    sed -i 's/dump|event|indexes/dump|indexes/' /opt/adminer.php && php -l /opt/adminer.php
COPY inception-notes /var/www/html/wp-content/themes/inception-notes
COPY website /srv/website
COPY nginx.conf /etc/nginx/demo.conf
COPY --chmod=755 start.sh /start
CMD ["/start"]
