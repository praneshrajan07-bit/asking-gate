FROM debian:12 AS bygg
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends npm ca-certificates && rm -rf /var/lib/apt/lists/*
COPY src/f/package.json /b/
RUN cd /b && npm install --no-audit --no-fund --loglevel=error

FROM debian:12 AS year
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      nodejs node-sqlite3 nginx-light systemd cron locales sqlite3 gawk xmlstarlet ca-certificates curl less vim-tiny \
 && rm -rf /var/lib/apt/lists/*
COPY --from=bygg /b/ /srv/baat/releases/2025-05-19/
COPY --chmod=644 src/f/hosts /etc/hosts
RUN --mount=type=bind,source=src,target=/src bash /src/year.sh
FROM year AS month
RUN --mount=type=bind,source=src,target=/src bash /src/month.sh
FROM month AS yesterday
RUN --mount=type=bind,source=src,target=/src bash /src/yesterday.sh
