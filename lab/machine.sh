# Sourced inside the bench. Needs $ROOT. Gives in_machine, start_services, dress, undress.
in_machine() { chroot "$ROOT" /usr/bin/env -i PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin HOME=/root LANG=C.UTF-8 "$@"; }
export -f in_machine; export ROOT
dress() {  # the parts of a running system that are never on a disk
  mount -t proc proc "$ROOT/proc"; mount --rbind /dev "$ROOT/dev"; mount -t sysfs sys "$ROOT/sys" 2>/dev/null
  mount -t tmpfs -o mode=755 run "$ROOT/run"; mkdir -p "$ROOT/run/lock"; chmod 1777 "$ROOT/run/lock"
  mount -t tmpfs -o mode=1777 shm "$ROOT/dev/shm" 2>/dev/null
  [ -e "$ROOT/etc/hosts" ] || : > "$ROOT/etc/hosts"; cp /etc/hosts "$ROOT/run/.hosts" && mount --bind "$ROOT/run/.hosts" "$ROOT/etc/hosts" 2>/dev/null; true
}
start_services() {  # $1 operator.json
  local n i name run user port rd
  n=$(jq '.services|length' "$1")
  # directories a service expects in /run, as the maker's packages declare them
  in_machine sh -c 'command -v systemd-tmpfiles >/dev/null && systemd-tmpfiles --create >/dev/null 2>&1'; 
  for u in mysql:mysqld postgres:postgresql redis:redis www-data:php; do
    in_machine sh -c "id ${u%%:*} >/dev/null 2>&1 && install -d -o ${u%%:*} -g ${u%%:*} -m 755 /run/${u##*:}"; done
  for ((i=0;i<n;i++)); do
    name=$(jq -r ".services[$i].name" "$1"); run=$(jq -r ".services[$i].run" "$1")
    user=$(jq -r ".services[$i].user // \"root\"" "$1"); port=$(jq -r ".services[$i].port // empty" "$1")
    in_machine su -s /bin/sh -c "$run" "$user" >"/work/svc-$name.log" 2>&1 & pid=$!
    if [ -n "$port" ]; then
      for t in $(seq 1 120); do (exec 3<>/dev/tcp/127.0.0.1/$port) 2>/dev/null && break; kill -0 $pid 2>/dev/null || break; sleep 0.25; done
      (exec 3<>/dev/tcp/127.0.0.1/$port) 2>/dev/null || { echo "FAIL start-$name"; tail -5 "/work/svc-$name.log" | sed 's/^/  | /'; }
    fi
  done
}
