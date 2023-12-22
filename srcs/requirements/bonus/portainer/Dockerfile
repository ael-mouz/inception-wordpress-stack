FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates tar && rm -rf /var/lib/apt/lists/*
ARG TARGETARCH
RUN curl -fsSL https://github.com/portainer/portainer/releases/download/2.33.3/portainer-2.33.3-linux-${TARGETARCH}.tar.gz -o /tmp/app.tgz && tar -xzf /tmp/app.tgz -C /opt && rm /tmp/app.tgz
WORKDIR /opt/portainer
COPY --chmod=755 tools/setup_portainer.sh /entrypoint
ENTRYPOINT ["/entrypoint"]
