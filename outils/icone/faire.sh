#!/bin/sh
# Refait toutes les icônes à partir de dessin.py.
cd "$(dirname "$0")" && docker run --rm --cpus 2 -v "$PWD":/i -v "${1:-/tmp}":/sortie -w /i python:3.12-slim sh -c 'apt-get -qq update >/dev/null && apt-get -qq install -y libcairo2 >/dev/null 2>&1 || exit 1; pip -q install cairosvg pillow 2>/dev/null; python dessin.py && python images.py; chown -R 1000:1000 /i /sortie/planche.png' && cd ../.. &&
	cp outils/icone/icone.png outils/icone/chargement.png . && cp outils/icone/icone.png outils/icone/icone-192.png outils/icone/apple-touch-icon.png web/ && cp outils/icone/bloomfall.ico web/favicon.ico
