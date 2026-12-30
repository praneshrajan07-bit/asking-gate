FROM debian:12 AS year
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      lighttpd php8.2-cgi php8.2-xml php8.2-mbstring dokuwiki ruby qrencode gawk cron locales less nano \
 && rm -rf /var/lib/apt/lists/*
COPY --chmod=644 src/f/hosts /etc/hosts
RUN --mount=type=bind,source=src,target=/src bash /src/year.sh
FROM year AS month
RUN --mount=type=bind,source=src,target=/src bash /src/month.sh
FROM month AS yesterday
RUN --mount=type=bind,source=src,target=/src bash /src/yesterday.sh
