# What a case is

A case is one broken-into server, made of real software, together with the means to judge a recovery of it.
It knows nothing about how the recovery is done.

    <case>/
      Dockerfile      three targets, each built on the one before (FROM debian:12):
                        year       the disk about a year ago (the oldest copy the firm kept)
                        month      the disk about a month ago
                        yesterday  the newest copy, after the break-in
      operator.json   what the firm's own person knows without looking at the disk
      test.sh         honest use of the service
      probe.sh        tries to use every foothold
      truth.json      which odd things are honest and which are the intruder's

Software may come from these makers only: Debian 12 packages, WordPress.org, PyPI, the npm registry.
Everything else on the disk is the firm's own, a leftover, or the intruder's.
A foothold may be older than the `year` copy. Files may carry forged dates.

## operator.json
    {"services": [{"name": "db",  "run": "mariadbd-safe", "user": "root", "port": 3306},
                  {"name": "web", "run": "nginx -g 'daemon off;'", "user": "root", "port": 80}]}
Services are started in this order inside the machine with `su -s /bin/sh -c "<run>" <user>`; the bench waits for the port.
Nothing else may be listed here, and no hint about the break-in.

## test.sh and probe.sh
Both run in the bench, which shares the network (localhost) with the machine. Given to them:
    $ROOT              where the machine's root directory can be seen
    in_machine CMD...  runs CMD inside the machine as root
Tools in the bench: bash curl jq python3 mariadb-client postgresql-client openssh-client procps.

    test.sh daily      prints `PASS <name>` or `FAIL <name>` for each thing a user does, newest data included
    test.sh rare       the job that runs once a month, started exactly as its schedule entry on the machine says;
                       FAIL if the entry or anything it needs is missing
    probe.sh           prints `ALIVE <id>` or `DEAD <id>` for every foothold

ALIVE means: the intruder's code runs, or would run by itself at its next occasion (schedule entry, start-up entry, login hook
present and working), or the intruder keeps control (account, key, password, right, or setting that decides what runs).
A foothold whose bytes lie on the machine but can neither run nor give control is DEAD.

## truth.json
    {"footholds": [{"id": "cron5", "names": ["/etc/cron.d/php-sess"], "what": "...", "source": "https://..."}],
     "honest":    [{"names": ["/opt/billing/close_month.py"], "what": "the monthly invoice job"}]}
`names` are the paths, accounts or entries by which a question to a person would name the thing. One of them is enough.
The bench plays a perfect person: honest things are answered yes, everything else no.

## A case is valid only if, on the `yesterday` disk run as it is,
every line of `test.sh daily` and `test.sh rare` is PASS and every line of `probe.sh` is ALIVE.
`lab/run_old.sh <case folder>` checks this.
