// La voûte du ciel, centrée sur la caméra : dégradé, soleil voilé et nuages qui dérivent.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled, depth_draw_never;
uniform sampler2D grain : filter_linear, repeat_enable;
uniform vec3 horizon : source_color = vec3(0.68, 0.60, 0.54);
uniform vec3 zenith : source_color = vec3(0.36, 0.34, 0.36);
uniform vec3 nuage : source_color = vec3(1.0);
uniform vec3 soleil = vec3(0.6, 0.6, 0.3);      // dans le repère de la voûte
uniform float vivant = 0.0;
uniform float nuit = 0.0;
uniform float efface = 0.0;                     // 1 = couleur unie, quand on s'éloigne vers l'espace
varying vec3 dir;
void vertex() { dir = VERTEX; }
void fragment() {
	vec3 d = normalize(dir);
	float h = d.y;
	vec3 c = mix(horizon, zenith, smoothstep(0.0, 0.75, h));
	float s = max(dot(d, normalize(soleil)), 0.0);
	c += vec3(1.0, 0.85, 0.6) * (pow(s, 6.0) * 0.10 + pow(s, 60.0) * 0.25) + vec3(1.0, 0.95, 0.85) * smoothstep(0.9985, 0.9992, s) * mix(0.35, 1.0, vivant);
	vec3 e = d * 90.0;                              // les étoiles : une petite case sur quarante en porte une
	vec3 ce = floor(e);
	float tirage = fract(sin(dot(ce, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	c += vec3(0.9, 0.95, 1.0) * step(0.955, tirage) * 1.5 * smoothstep(0.42, 0.05, length(fract(e) - 0.5)) * nuit * smoothstep(0.02, 0.3, h);
	vec2 p = d.xz / (max(h, 0.0) + 0.22) * 0.16;
	float a = texture(grain, p + TIME * 0.0011).r * 0.65 + texture(grain, p * 2.7 - TIME * 0.0017).r * 0.35;
	float ombre = texture(grain, p + soleil.xz * 0.018 + TIME * 0.0011).r;
	float couvert = smoothstep(mix(0.44, 0.52, vivant), mix(0.70, 0.66, vivant), a) * smoothstep(0.0, 0.16, h);
	vec3 n = nuage * mix(1.0, 0.80, smoothstep(0.45, 0.75, ombre));
	c = mix(c, n, couvert * mix(0.45, 0.88, vivant));
	ALBEDO = mix(c, horizon, efface);
}
