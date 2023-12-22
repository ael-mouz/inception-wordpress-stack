FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends vsftpd openssl && rm -rf /var/lib/apt/lists/*
COPY conf/vsftpd.conf /etc/vsftpd.conf
RUN mkdir -p /var/run/vsftpd/empty
COPY --chmod=755 tools/setup_ftp.sh /entrypoint
ENTRYPOINT ["/entrypoint"]
