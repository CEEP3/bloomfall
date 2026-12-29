// Les reliefs peints : la pente lue dans une image penche la lumière, sans ajouter un seul triangle.
// finesse : 0 = qualité légère (ni relief, ni reflets), 1 = tout. Voir scripts/rendu.gd.
global uniform float finesse;
vec3 bosseler(vec3 n, vec3 point, vec2 uv, vec2 pente) {
	vec3 px = dFdx(point), py = dFdy(point);
	vec2 ux = dFdx(uv), uy = dFdy(uv);
	float d = ux.x * uy.y - ux.y * uy.x;
	if (abs(d) < 1e-12) { return n; }
	vec3 tu = (px * uy.y - py * ux.y) * sign(d);
	vec3 tv = (py * ux.x - px * uy.x) * sign(d);
	return normalize(n + (tu / max(length(tu), 1e-9)) * pente.x + (tv / max(length(tv), 1e-9)) * pente.y);
}
