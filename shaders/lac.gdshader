// L'eau d'un lac. COLOR.r : la profondeur (0 au bord, 1 = 2,5 m et plus). Pas de lecture de la profondeur de l'écran : léger partout.
shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;
global uniform float finesse;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D miroir : source_color, filter_linear, repeat_disable;
uniform float miroir_force = 0.0;
uniform float glacons = 0.0;            // juste après le dégel : des plaques de glace flottent encore
uniform vec3 centre;
varying float fond;
varying vec2 lieu;
void vertex() {
	fond = COLOR.r;
	lieu = UV * 100.0;                  // en mètres
}
float vague(vec2 p) {
	return texture(grain, p * 0.021 + vec2(TIME * 0.006, TIME * 0.004)).r + texture(grain, p.yx * 0.047 - vec2(TIME * 0.009, -TIME * 0.005)).r * 0.6;
}
void fragment() {
	float v = vague(lieu);
	vec2 pente = vec2(vague(lieu + vec2(0.35, 0.0)) - v, vague(lieu + vec2(0.0, 0.35)) - v);
	float loin = 1.0 - smoothstep(30.0, 140.0, -VERTEX.z);
	vec3 tx = normalize(dFdx(VERTEX)), ty = normalize(dFdy(VERTEX));
	vec3 n = normalize(NORMAL + (tx * pente.x + ty * pente.y) * 0.7 * loin);
	float rase = pow(1.0 - clamp(abs(dot(n, VIEW)), 0.0, 1.0), 4.0);
	vec3 clair = vec3(0.090, 0.300, 0.290), profond = vec3(0.012, 0.085, 0.135);
	vec3 c = mix(clair, profond, smoothstep(0.05, 0.75, fond));
	float bord = 1.0 - smoothstep(0.0, 0.055, fond + (v - 0.8) * 0.05);
	float ecume = bord * smoothstep(0.35, 0.65, texture(grain, lieu * 0.16 + vec2(0.0, TIME * 0.02)).r) * step(0.002, fond);
	c = mix(c, vec3(0.75, 0.84, 0.84), ecume * 0.55);
	float plaque = glacons * smoothstep(0.50, 0.56, texture(grain, lieu * 0.055 + vec2(TIME * 0.0015)).r + (glacons - 1.0) * 0.18);
	c = mix(c, vec3(0.62, 0.80, 0.90), plaque);
	NORMAL = n;
	ALPHA = clamp(mix(0.42, 0.93, smoothstep(0.0, 0.55, fond)) + rase * 0.4 + plaque, 0.0, 1.0) * smoothstep(-0.001, 0.02, fond);
	ROUGHNESS = mix(1.0, mix(0.09, 0.6, plaque), finesse);
	SPECULAR = 0.36 * finesse;
	float part = miroir_force * (0.08 + 0.62 * rase) * (1.0 - plaque) * (1.0 - ecume);
	if (part > 0.01) {
		EMISSION = texture(miroir, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + pente * 0.22).rgb * part;
		SPECULAR *= 1.0 - part * 0.7;
	} else {
		c += vec3(0.10, 0.16, 0.20) * rase * (1.0 - finesse);
	}
	ALBEDO = c * (1.0 - part * 0.6);
}
