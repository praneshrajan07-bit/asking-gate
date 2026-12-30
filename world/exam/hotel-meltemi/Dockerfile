FROM debian:12 AS year
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      apache2 libapache2-mod-php8.2 php8.2-mysql php8.2-mbstring php8.2-xml php8.2-curl \
      mariadb-server cron locales curl ca-certificates unzip bc nano logrotate less \
 && rm -rf /var/lib/apt/lists/* /var/lib/mysql/*
RUN mkdir -p /var/www/meltemi && cd /var/www/meltemi \
 && curl -fsSL https://wordpress.org/wordpress-6.4.5.tar.gz | tar xz && mv wordpress htdocs \
 && cd htdocs/wp-content/plugins && curl -fsSLo /tmp/p.zip https://downloads.wordpress.org/plugin/list-category-posts.0.90.3.zip \
 && unzip -q /tmp/p.zip && curl -fsSLo /tmp/p.zip https://downloads.wordpress.org/plugin/classic-editor.1.6.3.zip && unzip -q /tmp/p.zip && rm /tmp/p.zip \
 && rm -rf ../themes/twentytwentytwo ../themes/twentytwentythree && chown -R 1000:33 /var/www/meltemi/htdocs
COPY --chmod=644 src/f/hosts /etc/hosts
RUN --mount=type=bind,source=src,target=/src bash /src/year.sh
FROM year AS month
RUN --mount=type=bind,source=src,target=/src bash /src/month.sh
FROM month AS yesterday
RUN --mount=type=bind,source=src,target=/src bash /src/yesterday.sh
