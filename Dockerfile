# Bloomfall sur le serveur CEEP3 : Godot fabrique la version web, puis Caddy la sert.
# ceep3/godot:4.8 est l'image locale du serveur (Godot officiel, voir ~/outils/godot/LISEZMOI.md).
FROM ceep3/godot:4.8 AS fabrique
WORKDIR /projet
COPY . .
RUN mkdir -p build/web build/windows && \
    sed -n 's/^config\/version="\(.*\)"/{"version":"\1"}/p' project.godot > build/web/version.json && grep -q version build/web/version.json && godot --headless --import >/dev/null 2>&1; \
    godot --headless --export-release "Web" build/web/index.html && \
    godot --headless --export-release "Windows Desktop" build/web/Bloomfall.exe

FROM caddy:2-alpine AS caddy

# Le relais des équipages (Node) et Caddy vivent dans le même conteneur.
FROM node:22-alpine
ENV NODE_ENV=production
WORKDIR /serveur
COPY serveur/package.json serveur/package-lock.json ./
RUN npm ci --no-audit --no-fund && npm cache clean --force
COPY serveur/equipage.js serveur/lancer.sh ./
COPY --from=caddy /usr/bin/caddy /usr/bin/caddy
COPY Caddyfile /etc/caddy/Caddyfile
COPY --from=fabrique /projet/build/web /srv
COPY web/ /srv/
EXPOSE 8080
CMD ["sh", "/serveur/lancer.sh"]
