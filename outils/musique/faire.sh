#!/bin/sh
# Enregistre toute la musique (image ceep3/voix : Python, numpy, soundfile et ffmpeg).
cd "$(dirname "$0")/../.." && docker run --rm --cpus "${COEURS:-2}" -v "$PWD":/p ceep3/voix sh -c 'mkdir -p /sortie && python /p/outils/musique/composer.py && rm -f /p/musique/*.ogg && for f in /sortie/*.wav; do n=$(basename $f .wav); c=2; case $n in *_basse) c=1;; esac; ffmpeg -v error -y -i $f -ar 32000 -ac $c -c:a libvorbis -q:a 3 /p/musique/$n.ogg; done; chown 1000:1000 /p/musique/*'
