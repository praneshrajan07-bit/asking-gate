#!/bin/bash
# makes fresh keys for this invented server; none is ever stored in the project
cd "$(dirname "$0")"; [ -f keys/known ] && exit 0; mkdir -p keys src/f/ssh src/f/sleutels
k() { ssh-keygen -q -t "$1" -b 2048 -N '' -C "$3" -f "$2"; }
k rsa src/f/ssh/haven_2014_rsa haven2014; k ed25519 src/f/ssh/ssh_host_ed25519_key root@edi01; k ed25519 keys/bakker bakker; k ed25519 keys/molen molen; k rsa keys/yildiz yildiz-eski
mv keys/*.pub src/f/sleutels/; for f in src/f/ssh/*.pub; do echo "[127.0.0.1]:2222 $(cut -d' ' -f1,2 "$f")"; done > keys/known
