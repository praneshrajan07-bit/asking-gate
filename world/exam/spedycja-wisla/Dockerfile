FROM debian:12 AS year
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      postgresql-15 postgresql-client-15 postgresql-plpython3-15 python3-venv python3-pip cron locales \
      curl ca-certificates less vim-tiny logrotate gawk \
 && rm -rf /var/lib/apt/lists/*
RUN mkdir -p /srv/apps/wisla-2021 && python3 -m venv /srv/apps/wisla-2021/venv \
 && /srv/apps/wisla-2021/venv/bin/pip install -q --no-cache-dir flask==3.0.3 gunicorn==22.0.0 psycopg2-binary==2.9.9 PyYAML==6.0.2 python-dateutil==2.9.0.post0
COPY --chmod=644 src/f/hosts /etc/hosts
RUN --mount=type=bind,source=src,target=/src bash /src/year.sh
FROM year AS month
RUN --mount=type=bind,source=src,target=/src bash /src/month.sh
FROM month AS yesterday
RUN /srv/apps/wisla-2021/venv/bin/pip install -q --no-cache-dir segno==1.6.1
RUN --mount=type=bind,source=src,target=/src bash /src/yesterday.sh
