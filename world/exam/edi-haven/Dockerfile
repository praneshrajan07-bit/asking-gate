FROM debian:12 AS bouw
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends gcc libc6-dev libpopt-dev && rm -rf /var/lib/apt/lists/*
COPY src/f/c/ /b/
RUN cd /b && gcc -O2 -s -shared -fPIC -Wl,-soname,libhavencrc.so.2 -o libhavencrc.so.2 havencrc.c && ln -s libhavencrc.so.2 libhavencrc.so \
 && gcc -O2 -s -o edi2vast edi2vast.c -L. -lhavencrc -lpopt

FROM debian:12 AS year
RUN apt-get update && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      openssh-server perl libtext-csv-perl libconfig-inifiles-perl libpopt0 sudo gawk zip cron locales less nano procps \
 && rm -rf /var/lib/apt/lists/*
COPY --chmod=644 src/f/hosts /etc/hosts
COPY --from=bouw --chmod=755 /b/edi2vast /usr/local/bin/edi2vast
COPY --from=bouw --chmod=644 /b/libhavencrc.so.2 /opt/haven/lib/libhavencrc.so.2
RUN --mount=type=bind,source=src,target=/src bash /src/year.sh
FROM year AS month
RUN --mount=type=bind,source=src,target=/src bash /src/month.sh
FROM month AS yesterday
RUN --mount=type=bind,source=src,target=/src bash /src/yesterday.sh
