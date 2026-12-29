// La nappe d'un lac : de la glace, et de l'eau là où elle a fondu. COLOR.r : la profondeur (0 au bord, 1 = 2,5 m et plus), COLOR.g : le numéro du lac.
// Pas de lecture de la profondeur de l'écran : léger partout.
shader_type spatial;
render_mode cull_disabled, depth_draw_never;
global uniform float finesse;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D gel : filter_linear, repeat_disable;             // 64 x 64 par face : 1 = la glace tient
uniform sampler2D miroir : source_color, filter_linear, repeat_disable;
uniform float miroir_force = 0.0;
uniform float lac = 0.0;                // celui que montre le miroir
uniform vec3 pousse = vec3(0.0);        // le cercle d'arrosage, comme sur le sol
uniform float rayon = 0.0;
uniform vec3 couleur_cercle : source_color = vec3(0.55, 0.85, 1.0);
uniform float force_cercle = 0.4;
uniform vec3 source = vec3(0.0, 1.0, 0.0);
uniform float onde = 2.0;
varying vec2 donnees;
varying vec3 ou;
void vertex() {
	donnees = COLOR.rg;
	ou = VERTEX;
}
float vague(vec2 p) {
	return texture(grain, p * 0.021 + vec2(TIME * 0.006, TIME * 0.004)).r + texture(grain, p.yx * 0.047 - vec2(TIME * 0.009, -TIME * 0.005)).r * 0.6;
}
void fragment() {
	float fond = donnees.r;
	vec2 lieu = UV * 471.0;             // en mètres
	float espace = smoothstep(140.0, 420.0, -VERTEX.z);
	float grand = texture(grain, UV * 2.0).r, moyen = texture(grain, UV * 13.0).r, fin = texture(grain, UV * 61.0).r;
	// Où la glace tient : le bruit découpe le bord de la débâcle, et des plaques s'en détachent.
	float g = texture(gel, clamp(UV, vec2(0.5 / 64.0), vec2(1.0 - 0.5 / 64.0))).r;
	g *= 1.0 - smoothstep(onde - 0.004, onde + 0.02, dot(normalize(ou), source)) * step(onde, 1.5);
	float derive = texture(grain, lieu * 0.030 + vec2(TIME * 0.0008, 0.0)).r;
	float glace = smoothstep(0.47, 0.53, g + (moyen - 0.5) * 0.55 * smoothstep(0.0, 0.1, g) * (1.0 - smoothstep(0.9, 1.0, g)));
	float plaques = step(0.02, g) * smoothstep(0.53, 0.56, derive + (g - 0.5) * 0.12) * smoothstep(0.03, 0.25, g);
	glace = max(glace, plaques * step(0.02, fond));
	float v = vague(lieu);
	vec2 pente = vec2(vague(lieu + vec2(0.35, 0.0)) - v, vague(lieu + vec2(0.0, 0.35)) - v) * (1.0 - glace);
	float loin = 1.0 - smoothstep(30.0, 140.0, -VERTEX.z);
	vec3 tx = normalize(dFdx(VERTEX)), ty = normalize(dFdy(VERTEX));
	vec3 n = normalize(NORMAL + (tx * pente.x + ty * pente.y) * 0.7 * loin);
	float rase = pow(1.0 - clamp(abs(dot(n, VIEW)), 0.0, 1.0), 4.0);
	// L'eau : claire au bord, sombre au large.
	vec3 c = mix(vec3(0.090, 0.300, 0.290), vec3(0.012, 0.085, 0.135), smoothstep(0.05, 0.75, fond));
	float bord = 1.0 - smoothstep(0.0, 0.055, fond + (v - 0.8) * 0.05);
	float ecume = bord * smoothstep(0.35, 0.65, texture(grain, lieu * 0.16 + vec2(0.0, TIME * 0.02)).r) * step(0.002, fond);
	c = mix(c, vec3(0.75, 0.84, 0.84), ecume * 0.55);
	// La glace : la même que sur le sol, plus sombre là où l'eau est profonde dessous, veinée de fissures blanches.
	float fissure = 1.0 - smoothstep(0.0, 0.05, abs(moyen - 0.5));
	float veine = 1.0 - smoothstep(0.0, 0.018, abs(texture(grain, lieu * 0.013 + 0.37).r - 0.5));
	vec3 cg = mix(vec3(0.34, 0.55, 0.70), vec3(0.55, 0.74, 0.84), grand * 0.6 + fin * 0.4) * (1.0 - 0.28 * fissure * (1.0 - espace));
	cg = mix(cg, cg * vec3(0.52, 0.72, 0.82), smoothstep(0.1, 0.9, fond) * 0.75);
	cg = mix(cg, vec3(0.80, 0.90, 0.95), veine * 0.45 * (1.0 - espace));
	c = mix(c, cg, glace);
	if (rayon > 0.0) {
		float d = distance(ou, pousse);
		float trait = 1.0 - smoothstep(0.06, 0.16, abs(d - rayon));
		c = mix(c, couleur_cercle, clamp((trait * 1.6 + (1.0 - smoothstep(rayon - 0.1, rayon, d)) * 0.14) * force_cercle, 0.0, 1.0));
	}
	NORMAL = n;
	float eau = clamp(mix(0.55, 0.95, smoothstep(0.0, 0.40, fond)) + rase * 0.4, 0.0, 1.0) * smoothstep(-0.001, 0.03, fond);
	ALPHA = mix(eau, smoothstep(-0.001, 0.05, fond), glace);
	ROUGHNESS = mix(1.0, mix(0.09, 0.22 + 0.25 * fissure + 0.2 * fin, glace), finesse);
	SPECULAR = 0.36 * finesse;
	float part = miroir_force * (1.0 - step(0.5, abs(donnees.g * 255.0 - lac))) * mix((0.08 + 0.62 * rase) * (1.0 - ecume), 0.12 + 0.34 * rase, glace);
	if (part > 0.01) {
		EMISSION = texture(miroir, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + pente * 0.22 + (fin - 0.5) * 0.006 * glace).rgb * part;
		SPECULAR *= 1.0 - part * 0.7;
	} else {
		c += vec3(0.10, 0.16, 0.20) * rase * (1.0 - finesse) * (1.0 - glace);
	}
	ALBEDO = c * (1.0 - part * 0.6);
}
