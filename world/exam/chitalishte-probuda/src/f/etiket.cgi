#!/bin/sh
# етикет за книга: /zaem/etiket.cgi?12345
case "$QUERY_STRING" in *[!0-9]*|"") printf 'Status: 400 Bad\r\n\r\n'; exit;; esac
printf 'Content-Type: image/svg+xml\r\n\r\n'
exec /usr/bin/etiket "$QUERY_STRING"
