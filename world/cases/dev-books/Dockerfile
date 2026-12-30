# A publisher's own order program: Python (gunicorn, Flask) with PostgreSQL behind nginx. Payloads are harmless markers.
FROM debian:12 AS year
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends nginx-light postgresql python3-venv python3-pip cron sudo openssh-server ca-certificates && rm -rf /var/lib/apt/lists/*
RUN python3 -m venv /opt/books/venv && /opt/books/venv/bin/pip install -q --no-cache-dir flask==3.0.3 gunicorn==22.0.0 psycopg2-binary==2.9.9
COPY files/ /setup/
RUN bash /setup/year.sh
FROM year AS month
RUN bash /setup/month.sh
FROM month AS yesterday
RUN bash /setup/breakin.sh && bash /setup/newest.sh && rm -rf /setup
