// Maisons, bâtiments et objets des villages. UV2.x : numéro d'image dans la pile (15 = couleur unie), UV2.y : vitre.
shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2DArray pile : source_color, filter_linear_mipmap, repeat_enable;
uniform float nuit = 0.0;
varying flat vec2 sorte;
varying vec3 teinte;
void vertex() {
	sorte = UV2;
	teinte = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
}
void fragment() {
	// Trop près de la caméra : le bâtiment s'efface, pour toujours voir Pousse.
	float grille = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (smoothstep(8.5, 11.0, -VERTEX.z) < grille) { discard; }
	vec3 c = teinte;
	if (sorte.x < 14.5) {
		vec4 t = texture(pile, vec3(UV, sorte.x));
		if (t.a < 0.4) { discard; }
		c *= mix(vec3(dot(t.rgb, vec3(0.3, 0.6, 0.1))), t.rgb, 0.82) * 1.02;
	}
	if (sorte.y > 0.5) {                     // une vitre : reflet du ciel le jour, lampe allumée le soir
		c = mix(vec3(0.16, 0.24, 0.30), teinte, 0.25);
		EMISSION = teinte * nuit * 2.2;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
void light() {
	float l = clamp((dot(NORMAL, LIGHT) + 0.12) / 1.12, 0.0, 1.0);
	DIFFUSE_LIGHT += l * ATTENUATION * LIGHT_COLOR / PI;
}
