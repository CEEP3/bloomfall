# Bloomfall sur le serveur CEEP3 : Godot fabrique la version web, puis Caddy la sert.
# ceep3/godot:4.8 est l'image locale du serveur (Godot officiel, voir ~/outils/godot/LISEZMOI.md).
FROM ceep3/godot:4.8 AS fabrique
WORKDIR /projet
COPY . .
RUN mkdir -p build/web build/windows && godot --headless --import >/dev/null 2>&1; \
    godot --headless --export-release "Web" build/web/index.html && \
    godot --headless --export-release "Windows Desktop" build/web/Bloomfall.exe

FROM caddy:2-alpine
COPY Caddyfile /etc/caddy/Caddyfile
COPY --from=fabrique /projet/build/web /srv
EXPOSE 8080
