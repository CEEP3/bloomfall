#!/bin/sh
# Filme des scènes avec la carte graphique du serveur : outils/film.sh scène:partie.dat scène:- …
# (résultats : ~/outils/bloomfall-auto/film/<scène>.avi ; image ceep3/godot-gpu : voir film/image/Dockerfile)
F=$HOME/outils/bloomfall-auto/film
docker run -d --rm --name "${NOM:-bf-film}" --device /dev/dri --cpus "${COEURS:-4}" -v "$(cd "$(dirname "$0")/.." && pwd)":/projet:ro -v "$F":/cap ceep3/godot-gpu sh -c '
export XDG_RUNTIME_DIR=/tmp/r WAYLAND_DISPLAY=w0; mkdir -p -m700 /tmp/r
weston --backend=headless-backend.so --use-gl --width=1920 --height=1080 --socket=w0 --idle-time=0 >/tmp/w.log 2>&1 & sleep 3
cp -r /projet /p; cd /p
sed -i "s/^window\/stretch\/mode/window\/size\/window_width_override=1920\nwindow\/size\/window_height_override=1080\n&/" project.godot
printf "\n[editor]\nmovie_writer/video_quality=0.93\n" >> project.godot
for s in "$@"; do
  U=/root/.local/share/godot/app_userdata/Bloomfall; rm -rf "$U"; mkdir -p "$U"
  [ "${s#*:}" = - ] || cp "/cap/${s#*:}" "$U/sauvegarde2.dat"
  n=${s%%:*}; date "+%T $n"
  timeout 1500 godot --display-driver wayland --rendering-driver opengl3 --write-movie "/cap/$n.part.avi" --fixed-fps 30 --disable-vsync -s outils/film.gd -- "$n" 2>&1 | grep -E -A3 "SCRIPT|Parse|movie in" | grep -v "RID\|leaked" | head -20
  mv "/cap/$n.part.avi" "/cap/$n.avi"; chown 1000:1000 "/cap/$n.avi"; ls -la "/cap/$n.avi"
done; date "+%T fini"' film "$@"
