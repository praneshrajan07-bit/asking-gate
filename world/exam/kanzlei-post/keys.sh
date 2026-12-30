#!/bin/bash
# makes a fresh house certificate for this invented firm; no key is ever stored in the project
cd "$(dirname "$0")"; [ -f keys/haus.pem ] && exit 0; export MSYS_NO_PATHCONV=1; mkdir -p keys src/f/tls; H=kanzlei-woerner.example
openssl req -x509 -newkey rsa:2048 -nodes -days 10950 -subj "/O=Kanzlei Dr. Woerner/CN=Kanzlei Hauszertifikat" -keyout keys/haus.key -out keys/haus.pem 2>/dev/null
openssl req -newkey rsa:2048 -nodes -subj "/O=Kanzlei Dr. Woerner/CN=post.$H" -keyout src/f/tls/post.key -out keys/post.csr 2>/dev/null
echo "subjectAltName=DNS:post.$H,DNS:imap.$H" > keys/ext
openssl x509 -req -in keys/post.csr -CA keys/haus.pem -CAkey keys/haus.key -CAcreateserial -days 10800 -extfile keys/ext -out src/f/tls/post.pem 2>/dev/null
cp keys/haus.pem src/ca.pem
