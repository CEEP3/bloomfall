// Tout ce que le vaisseau, les colons et Pousse ont fabriqué. UV2.x : numéro d'image dans la pile (15 = couleur unie).
// UV2.y : 0 mat, 1 fenêtre qui s'allume le soir, 2 toujours allumé, 3 brillant (coque, métal). Voir outils/atelier.gd.
shader_type spatial;
render_mode cull_disabled;
uniform sampler2DArray pile : source_color, filter_linear_mipmap, repeat_enable;
uniform float nuit = 0.0;
uniform float efface = 1.0;              // 1 : s'efface tout près de la caméra
uniform float vent = 0.0;                // les cultures ondulent
uniform vec3 ciel : source_color = vec3(0.62, 0.74, 0.86);
varying flat vec2 sorte;
varying vec3 teinte;
varying vec3 haut;
void vertex() {
	sorte = UV2;
	if (vent > 0.0) {
		vec3 lieu = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float souffle = sin(TIME * 1.7 + dot(lieu, vec3(0.55, 0.35, 0.6))) + 0.4 * sin(TIME * 4.3 + dot(lieu, vec3(2.3, 1.7, 1.9)));
		VERTEX.xz += vec2(0.8, 0.5) * souffle * vent * pow(max(VERTEX.y - 0.14, 0.0), 1.4);
	}
	teinte = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	haut = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void fragment() {
	// Trop près de la caméra : le bâtiment s'efface, pour toujours voir Pousse.
	if (efface > 0.5) {
		float grille = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (smoothstep(8.5, 11.0, -VERTEX.z) < grille) { discard; }
	}
	vec3 c = teinte;
	if (sorte.x < 14.5) { c *= texture(pile, vec3(UV, sorte.x)).rgb; }
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	float rase = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float vers_ciel = clamp(dot(reflect(-VIEW, NORMAL), haut) * 0.7 + 0.35, 0.0, 1.0);
	float brille = 0.0;
	if (sorte.y > 0.5 && sorte.y < 1.5) {    // une vitre : le ciel s'y reflète le jour, la lampe brûle le soir
		c = mix(vec3(0.12, 0.30, 0.38), teinte * 0.4, 0.12);
		EMISSION = teinte * vec3(1.0, 0.85, 0.7) * nuit * 1.5 + ciel * (0.22 + 0.55 * rase) * vers_ciel * (1.0 - nuit * 0.85);
		brille = 1.0;
	} else if (sorte.y > 1.5 && sorte.y < 2.5) {
		EMISSION = teinte * 1.3;
	} else if (sorte.y > 2.5) {
		EMISSION = ciel * (0.025 + 0.30 * rase) * vers_ciel * (1.0 - nuit * 0.8);
		brille = 0.6;
	}
	ALBEDO = c;
	ROUGHNESS = mix(1.0, 0.35, brille);
	SPECULAR = 0.0;
	METALLIC = 0.0;
}
void light() {
	float l = clamp((dot(NORMAL, LIGHT) + 0.12) / 1.12, 0.0, 1.0);
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
	float r = 1.0 - ROUGHNESS;
	if (r > 0.1) {
		float e = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(20.0, 110.0, r));
		SPECULAR_LIGHT += e * r * ATTENUATION * LIGHT_COLOR * 0.35;
	}
}
