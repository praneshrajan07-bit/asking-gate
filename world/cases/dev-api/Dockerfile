# A delivery firm's own interface: Node with Redis. Payloads are harmless markers.
FROM debian:12 AS year
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends nodejs redis-server cron curl python3 ca-certificates && rm -rf /var/lib/apt/lists/*
RUN mkdir -p /srv/api/node_modules && cd /srv/api/node_modules && for p in ms-2.1.3 dayjs-1.11.13 nanoid-3.3.7 semver-7.6.3 mime-3.0.0; do n=${p%-*}; mkdir $n && curl -sf https://registry.npmjs.org/$n/-/$p.tgz | tar xz --strip 1 -C $n; done
COPY files/ /setup/
RUN bash /setup/year.sh
FROM year AS month
RUN bash /setup/month.sh
FROM month AS yesterday
RUN bash /setup/breakin.sh && bash /setup/newest.sh && rm -rf /setup
