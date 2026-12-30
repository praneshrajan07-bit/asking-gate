# A town office's old ticket desk: Apache, PHP, SQLite, years of hand work. Payloads are harmless markers.
FROM debian:12 AS year
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends apache2 libapache2-mod-php8.2 php8.2-sqlite3 sqlite3 cron rsync python3 ca-certificates && rm -rf /var/lib/apt/lists/*
COPY files/ /setup/
RUN bash /setup/year.sh
FROM year AS month
RUN bash /setup/month.sh
FROM month AS yesterday
RUN bash /setup/breakin.sh && bash /setup/newest.sh && rm -rf /setup
