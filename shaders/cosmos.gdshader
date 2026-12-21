// Le ciel vu de l'espace : des étoiles de toutes tailles, et une longue nébuleuse douce. Une sphère autour de la caméra.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_front, depth_draw_never, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float force = 1.0;
varying vec3 dir;
void vertex() { dir = VERTEX; }
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float g(vec3 d, float e, float flou) {                 // le grain, sans couture : trois projections mêlées
	vec3 p = abs(d); p = pow(p, vec3(4.0)); p /= p.x + p.y + p.z;
	return textureLod(grain, d.yz * e, flou).r * p.x + textureLod(grain, d.xz * e + 0.37, flou).r * p.y + textureLod(grain, d.xy * e + 0.71, flou).r * p.z;
}
vec3 etoiles(vec3 d, float n, float rare, float gros) {
	vec3 e = d * n, c = floor(e);
	float t = h(c);
	vec3 o = vec3(h(c + 3.1), h(c + 7.7), h(c + 5.3)) * 0.5 + 0.25;
	float l = smoothstep(gros, 0.0, length(fract(e) - o)) * step(rare, t);
	float eclat = 0.55 + 0.45 * sin(TIME * (0.6 + t * 2.0) + t * 90.0);
	return mix(vec3(0.72, 0.84, 1.0), vec3(1.0, 0.86, 0.68), h(c + 11.0)) * l * eclat;
}
void fragment() {
	vec3 d = normalize(dir);
	vec3 axe = normalize(vec3(0.35, 0.55, -0.45));
	float bande = exp(-pow(dot(d, axe) * 2.6, 2.0));
	float a = g(d, 0.16, 3.0), b = g(d, 0.42, 3.0), f = g(d, 1.3, 2.0);
	float nuee = bande * smoothstep(0.25, 0.85, a * 0.55 + b * 0.30 + f * 0.15 + 0.12 * bande);
	vec3 c = mix(vec3(0.010, 0.012, 0.030), vec3(0.022, 0.016, 0.045), smoothstep(-0.6, 0.8, d.y));
	c += mix(vec3(0.10, 0.055, 0.17), vec3(0.055, 0.15, 0.19), smoothstep(0.30, 0.70, b)) * nuee * (0.75 + 0.5 * f);
	c += vec3(0.26, 0.14, 0.11) * pow(nuee, 3.0) * smoothstep(0.45, 0.75, f) * 0.8;
	c *= 1.0 - 0.6 * bande * smoothstep(0.54, 0.70, g(d, 0.30, 2.5));      // des voiles de poussière sombre
	c += etoiles(d, 46.0, 0.955, 0.13) * 1.5 + etoiles(d, 105.0, 0.95 - 0.05 * bande, 0.20) * 0.8 + etoiles(d, 200.0, 0.93 - 0.10 * bande, 0.28) * 0.42;
	ALBEDO = c * force;
}
