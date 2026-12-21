// Maisons et bâtiments des colons : les couleurs peintes sur la maille ; ce qui a une transparence (fenêtres,
// lampes) s'allume le soir.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform float nuit = 0.0;
varying vec4 teinte;
void vertex() {
	teinte = vec4(mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb)), 1.0 - COLOR.a);
}
void fragment() {
	// Trop près de la caméra : le bâtiment s'efface, pour toujours voir Pousse.
	float grille = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (smoothstep(6.0, 15.0, -VERTEX.z) < grille) { discard; }
	ALBEDO = teinte.rgb;
	EMISSION = teinte.rgb * teinte.a * nuit * 1.6;
	ROUGHNESS = 1.0;
}
