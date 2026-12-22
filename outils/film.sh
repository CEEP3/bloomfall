#!/bin/sh
# Filme des scènes avec la carte graphique du serveur : outils/film.sh scène:partie.dat scène:- …
# (résultats : ~/outils/bloomfall-auto/film/<scène>.avi ; image ceep3/godot-gpu : voir film/image/Dockerfile)
F=$HOME/outils/bloomfall-auto/film
docker rm -f "${NOM:-bf-film}" >/dev/null 2>&1; docker run -d --name "${NOM:-bf-film}" --device /dev/dri --cpus "${COEURS:-4}" -v "$(cd "$(dirname "$0")/.." && pwd)":/projet:ro -v "$F":/cap ceep3/godot-gpu sh -c '
export XDG_RUNTIME_DIR=/tmp/r WAYLAND_DISPLAY=w0; mkdir -p -m700 /tmp/r
weston --backend=headless-backend.so --use-gl --width=1920 --height=1080 --socket=w0 --idle-time=0 >/tmp/w.log 2>&1 & sleep 3
cp -r /projet /p; cd /p
sed -i "s/^window\/stretch\/mode/window\/size\/window_width_override=1920\nwindow\/size\/window_height_override=1080\n&/" project.godot
printf "\n[editor]\nmovie_writer/video_quality=0.93\n" >> project.godot
godot --headless --import >/dev/null 2>&1      # les scripts et les images ajoutés depuis la dernière fois
for s in "$@"; do
  U=/root/.local/share/godot/app_userdata/Bloomfall; rm -rf "$U"; mkdir -p "$U"
  [ "${s#*:}" = - ] || cp "/cap/${s#*:}" "$U/sauvegarde2.dat"
  n=${s%%:*}; date "+%T $n"
  for essai in 1 2 3 4 5 6; do                # le pilote de la carte plante parfois : on recommence la prise
    timeout 1500 godot --display-driver wayland --rendering-driver opengl3 --write-movie "/cap/$n.part.avi" --fixed-fps 30 --disable-vsync -s outils/film.gd -- "$n" >/tmp/o 2>&1; code=$?
    grep -E -A3 "SCRIPT|Parse|movie in|pré" /tmp/o | grep -v "RID\|leaked" | head -20; echo "$n essai $essai : code $code"
    [ $code = 0 ] && break; sleep 2
  done
  [ $code = 0 ] && mv "/cap/$n.part.avi" "/cap/$n.avi"; chown 1000:1000 "/cap/$n.avi"; ls -la "/cap/$n.avi"
done; date "+%T fini"' film "$@"
