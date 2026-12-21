#!/bin/sh
# Deux programmes dans le conteneur : le relais des équipages et Caddy. Si l'un s'arrête, tout redémarre.
node /serveur/equipage.js &
R=$!
caddy run --config /etc/caddy/Caddyfile --adapter caddyfile &
C=$!
trap 'kill $R $C 2>/dev/null; exit 0' TERM INT
while kill -0 $R 2>/dev/null && kill -0 $C 2>/dev/null; do sleep 2; done
kill $R $C 2>/dev/null
exit 1
