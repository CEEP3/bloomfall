// Arbres, buissons et rochers : grandes facettes nettes, plus sombres en bas, et un peu de vent dans les feuilles.
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform float vent = 0.0;
uniform float sommet = 3.0;                     // hauteur où la couleur est la plus claire
uniform float efface = 0.0;                     // 1 = devient transparent devant la caméra
varying vec3 teinte;
varying float haut;
void vertex() {
	teinte = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, COLOR.rgb));
	haut = clamp(VERTEX.y / sommet, 0.0, 1.0);
	vec3 o = MODEL_MATRIX[3].xyz;
	float phase = dot(o, vec3(0.31, 0.17, 0.23));
	float f = vent * haut * haut;
	VERTEX.x += (sin(TIME * 1.1 + phase) + 0.4 * sin(TIME * 2.7 + VERTEX.z * 1.3 + phase)) * f;
	VERTEX.z += cos(TIME * 0.9 + phase + VERTEX.x) * f * 0.7;
}
void fragment() {
	if (efface > 0.5) {
		float seuil = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (smoothstep(5.0, 12.0, -VERTEX.z) < seuil) { discard; }
	}
	ALBEDO = min(teinte * mix(1.3, 1.85, haut), vec3(0.75));
	ROUGHNESS = 1.0;
}
