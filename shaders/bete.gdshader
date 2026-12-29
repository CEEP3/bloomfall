// Animaux et colons : leurs gestes sont gravés dans une image (une colonne par sommet, une ligne par instant).
// INSTANCE_CUSTOM : x = 0 il marche, 1 il se repose ; y = décalage ; z = vitesse des gestes ;
// w = teinte (0..1), plus, pour un colon, son métier (1 paysan, 2 bâtisseur, 3 jardinier, 4 puisatier, 5 chercheur ; 0 aucun).
shader_type spatial;
render_mode specular_disabled;
global uniform float finesse;
uniform sampler2D gestes : filter_nearest, repeat_disable;
uniform float images = 20.0;
uniform float clair = 1.0;
uniform bool colon = false;
uniform bool taches = false;             // les taches claires sur le dos des cerfs
varying vec3 teinte;
varying vec3 lieu;                       // la place du point sur le colon debout, bras écartés
varying flat float corps;
varying flat float chair;                // 1 = peau : la lumière y entre un peu et ressort rouge
varying flat float lueur;
varying vec3 equipe;
varying vec3 pantalon;
vec3 geste(int x, float n, float quoi) { return texelFetch(gestes, ivec2(x, int(mod(n, images) + quoi * images)), 0).xyz; }
void vertex() {
	float t = (TIME * INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.y) * images;
	int x = int(UV2.x + 0.5);
	float quoi = floor(INSTANCE_CUSTOM.x + 0.5);
	lieu = VERTEX;
	corps = 0.0;
	chair = colon && COLOR.a > 0.25 && COLOR.a < 0.55 ? 1.0 : 0.0;
	VERTEX = mix(geste(x, floor(t), quoi), geste(x, floor(t) + 1.0, quoi), fract(t));
	float passage = abs(INSTANCE_CUSTOM.x - quoi);
	if (passage > 0.01) {                    // entre deux gestes, on glisse de l'un à l'autre
		VERTEX = mix(VERTEX, mix(geste(x, floor(t), 1.0 - quoi), geste(x, floor(t) + 1.0, 1.0 - quoi), fract(t)), passage);
	}
	lueur = 0.0;
	teinte = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb)) * clair;
	if (!colon) {
		lueur = UV2.y;
		if (COLOR.a < 0.5) {                 // les ailes d'un papillon : à chacun ses couleurs
			float w = INSTANCE_CUSTOM.w;
			teinte *= w < 0.2 ? vec3(1.0, 0.36, 0.05) : (w < 0.4 ? vec3(0.13, 0.42, 0.95) : (w < 0.6 ? vec3(1.0, 0.72, 0.12) : (w < 0.8 ? vec3(0.62, 0.22, 0.80) : vec3(0.95, 0.90, 0.80))));
		} else {
			teinte *= 0.90 + 0.20 * INSTANCE_CUSTOM.w;
		}
	}
	if (colon) {
		float w = fract(INSTANCE_CUSTOM.w);
		float metier = floor(INSTANCE_CUSTOM.w + 0.001);
		// Opacité 0.7 = la tenue (dessinée plus bas), 0.4 = peau, 0.1 = cheveux.
		float n = fract(w * 7.3), m = fract(w * 3.7 + 0.2), e = fract(w * 5.1 + 0.1);
		vec3 peau = mix(mix(vec3(0.78, 0.47, 0.33), vec3(0.50, 0.25, 0.13), smoothstep(0.2, 0.7, n)), vec3(0.23, 0.11, 0.06), smoothstep(0.7, 1.0, n));
		vec3 poil = m < 0.3 ? vec3(0.03, 0.02, 0.02) : (m < 0.55 ? vec3(0.13, 0.055, 0.02) : (m < 0.75 ? vec3(0.50, 0.30, 0.09) : (m < 0.9 ? vec3(0.36, 0.09, 0.02) : vec3(0.45, 0.44, 0.43))));
		equipe = e < 0.2 ? vec3(0.85, 0.24, 0.05) : (e < 0.4 ? vec3(0.08, 0.36, 0.36) : (e < 0.6 ? vec3(0.80, 0.50, 0.08) : (e < 0.8 ? vec3(0.13, 0.22, 0.48) : vec3(0.55, 0.13, 0.14))));
		if (metier > 3.5) { equipe = metier < 4.5 ? vec3(0.05, 0.30, 0.62) : vec3(0.72, 0.70, 0.78); }   // en bleu, ou en blouse claire
		pantalon = m < 0.5 ? vec3(0.30, 0.24, 0.17) : vec3(0.13, 0.17, 0.25);
		corps = COLOR.a > 0.55 && COLOR.a < 0.85 ? 1.0 : 0.0;
		teinte = COLOR.a > 0.55 ? teinte : (COLOR.a > 0.25 ? peau : poil);
		float sorte = floor(UV2.y + 0.5);
		bool cache = false;
		if (sorte > 0.5 && sorte < 3.5) { cache = abs(sorte - metier) > 0.5; }
		if (sorte > 3.5 && sorte < 4.5) { cache = fract(w * 11.3) > 0.28; }
		if (sorte > 4.5) { cache = fract(w * 11.3) < 0.55 || fract(w * 11.3) > 0.85; }
		if (cache) { VERTEX = vec3(0.0, 1.0, 0.0); }
	}
}
void fragment() {
	vec3 c = teinte;
	if (corps > 0.5) {
		vec3 p = lieu;
		float ax = abs(p.x);
		vec3 cuir = vec3(0.20, 0.105, 0.055);
		vec3 creme = vec3(0.70, 0.66, 0.58);
		if (p.y < 0.98 && ax < 0.75) {                     // le pantalon, ses genouillères et ses bottes
			c = pantalon * (1.0 - 0.35 * smoothstep(0.012, 0.0, abs(ax - 0.52)));
			if (p.z > 0.0 && p.y > 0.42 && p.y < 0.62) { c = pantalon * 1.5; }
			if (p.y < 0.36) { c = cuir; }
			if (p.y < 0.06) { c = vec3(0.05); }
			if (p.y > 0.32 && p.y < 0.38) { c = cuir * 1.7; }
		} else if (ax > 1.28) {                             // les gants
			c = ax < 1.36 ? cuir * 1.7 : cuir * 1.25;
		} else if (ax > 0.74) {                             // les manches retroussées, une bande de couleur
			c = ax > 0.92 && ax < 1.02 ? equipe * 1.25 : creme;
			if (ax > 1.20) { c = creme * 0.72; }
		} else {                                            // la veste : col, fermeture, poches, ceinture
			c = equipe;
			if (p.y > 1.72) { c = creme; }
			if (p.z > 0.0 && ax < 0.10 && p.y > 1.08) { c = creme; }
			if (p.z > 0.0 && ax < 0.018 && p.y > 1.08) { c = vec3(0.12); }
			if (p.z > 0.0 && ax > 0.20 && ax < 0.44 && p.y > 1.18 && p.y < 1.36) { c = equipe * (p.y > 1.31 ? 0.55 : 0.75); }
			if (p.z < 0.0 && ax < 0.30 && p.y > 1.15 && p.y < 1.65) { c = creme * 0.8; }
			if (p.y < 1.09) { c = ax < 0.08 && p.z > 0.0 ? vec3(0.75, 0.52, 0.20) : cuir; }
		}
		c *= clair;
	}
	if (taches && lieu.y > 1.13 && lieu.y < 1.42 && lieu.z > -0.40 && lieu.z < 0.62 && abs(lieu.x) > 0.055) {
		vec2 g = vec2(lieu.z, lieu.y + abs(lieu.x) * -0.7) * 9.0;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		float r = 0.24 + 0.07 * fract(sin(dot(floor(g), vec2(12.9, 78.2))) * 43758.5);
		c = mix(c, vec3(0.93, 0.78, 0.60), smoothstep(r, r - 0.07, distance(fract(g), vec2(0.5))));
	}
	if (!colon) {                            // un duvet clair au bord, et les étoiles des raies
		c *= 1.0 + 0.55 * pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5);
		EMISSION = c * lueur * 1.4;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
void light() {
	float n = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp((n + 1.0) * 0.25, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	// La peau, les oreilles, le duvet : un peu de lumière passe au travers, chaude, surtout à la limite de l'ombre.
	float limite = smoothstep(-0.55, 0.05, n) * smoothstep(0.65, 0.05, n);
	float contre = pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 2.0) * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	DIFFUSE_LIGHT += (mix(vec3(0.16, 0.10, 0.06), vec3(0.46, 0.10, 0.05), chair) * limite + vec3(1.0, 0.72, 0.5) * contre * 0.8) * finesse * (ATTENUATION * 0.7 + 0.3) * LIGHT_COLOR / PI;
}
