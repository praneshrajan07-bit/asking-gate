# A web shop on WordPress. Footholds follow a host's published account of August 2026 (see truth.json); payloads are harmless markers.
FROM debian:12 AS year
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      nginx-light php8.2-fpm php8.2-mysql php8.2-xml mariadb-server cron curl unzip python3 ca-certificates && rm -rf /var/lib/apt/lists/*
RUN cd /tmp && curl -sfLO https://wordpress.org/wordpress-6.8.3.tar.gz && mkdir -p /var/www && tar xzf wordpress-6.8.3.tar.gz -C /var/www && mv /var/www/wordpress /var/www/shop \
 && for p in contact-form-7.6.1.3 classic-editor.1.6.7; do curl -sfLo p.zip https://downloads.wordpress.org/plugin/$p.zip && unzip -q p.zip -d /var/www/shop/wp-content/plugins; done; rm -f /tmp/*
COPY files/ /setup/
RUN bash /setup/year.sh
FROM year AS month
RUN bash /setup/month.sh
FROM month AS yesterday
RUN bash /setup/breakin.sh && bash /setup/newest.sh && rm -rf /setup
