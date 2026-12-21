// Animaux et colons : leurs gestes sont gravés dans une image (une colonne par sommet, une ligne par instant).
// INSTANCE_CUSTOM : x = 0 il marche, 1 il se repose ; y = décalage ; z = vitesse des gestes ; w = teinte.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
uniform sampler2D gestes : filter_nearest, repeat_disable;
uniform float images = 20.0;
uniform float clair = 1.0;
uniform vec3 habit : source_color = vec3(0.0);           // couleurs des combinaisons (noir : on garde celles du modèle)
varying vec3 teinte;
vec3 geste(int x, float n, float quoi) { return texelFetch(gestes, ivec2(x, int(mod(n, images) + quoi * images)), 0).xyz; }
void vertex() {
	float t = (TIME * INSTANCE_CUSTOM.z + INSTANCE_CUSTOM.y) * images;
	int x = int(UV2.x + 0.5);
	float quoi = floor(INSTANCE_CUSTOM.x + 0.5);
	VERTEX = mix(geste(x, floor(t), quoi), geste(x, floor(t) + 1.0, quoi), fract(t));
	teinte = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb)) * clair;
	if (habit.r + habit.g + habit.b > 0.0) {
		// Les colons : opacité 0.7 = couleur de l'équipe, 0.4 = peau, 0.1 = cheveux.
		vec3 equipe = 0.5 + 0.5 * cos(6.283 * (INSTANCE_CUSTOM.w + vec3(0.0, 0.33, 0.67)));
		float n = fract(INSTANCE_CUSTOM.w * 7.3), m = fract(INSTANCE_CUSTOM.w * 3.7 + 0.2);
		vec3 peau = mix(mix(vec3(0.78, 0.47, 0.33), vec3(0.50, 0.25, 0.13), smoothstep(0.2, 0.7, n)), vec3(0.23, 0.11, 0.06), smoothstep(0.7, 1.0, n));
		vec3 poil = m < 0.3 ? vec3(0.03, 0.02, 0.02) : (m < 0.55 ? vec3(0.13, 0.055, 0.02) : (m < 0.75 ? vec3(0.50, 0.30, 0.09) : (m < 0.9 ? vec3(0.36, 0.09, 0.02) : vec3(0.45, 0.44, 0.43))));
		teinte = COLOR.a > 0.85 ? teinte : (COLOR.a > 0.55 ? mix(equipe, vec3(0.8, 0.5, 0.3), 0.35) * 0.95 : (COLOR.a > 0.25 ? peau : poil));
	}
}
void fragment() { ALBEDO = teinte; ROUGHNESS = 1.0; }
