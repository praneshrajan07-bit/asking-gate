FROM debian:12
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      bash curl jq python3 mariadb-client postgresql-client openssh-client procps fuse3 ca-certificates rsync iproute2 util-linux python3-fusepy \
 && rm -rf /var/lib/apt/lists/*
COPY *.sh /lab/
