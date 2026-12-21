// Papillons, abeilles, oiseaux et raies : les ailes (loin de l'axe du corps) battent toutes seules.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
uniform float rythme = 14.0;
uniform float ampleur = 0.8;
varying vec3 teinte;
void vertex() {
	teinte = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	vec3 o = MODEL_MATRIX[3].xyz;
	float phase = fract(dot(o, vec3(0.013, 0.021, 0.017))) * 6.28;
	VERTEX.y += abs(VERTEX.x) * sin(TIME * rythme + phase) * ampleur;
}
void fragment() { ALBEDO = min(teinte * 1.8, vec3(0.8)); ROUGHNESS = 1.0; }
