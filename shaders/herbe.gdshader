// Brins d'herbe et fleurs : ils ondulent au vent, la base plus sombre que la pointe.
shader_type spatial;
render_mode cull_disabled;
uniform float hauteur = 0.8;
varying vec3 teinte;
varying vec3 debout;
void vertex() {
	float t = clamp(VERTEX.y / hauteur, 0.0, 1.0);
	float phase = MODEL_MATRIX[3].x * 0.35 + MODEL_MATRIX[3].z * 0.3;
	VERTEX.x += sin(TIME * 1.8 + phase) * 0.13 * t * t;
	VERTEX.z += cos(TIME * 1.3 + phase * 1.4) * 0.09 * t * t;
	// Tous les brins sont éclairés comme le sol qui les porte, devant comme derrière.
	debout = normalize((VIEW_MATRIX * vec4(normalize(MODEL_MATRIX[3].xyz), 0.0)).xyz);
	teinte = COLOR.rgb * mix(0.75, 1.35, t);
}
void fragment() { NORMAL = debout; ALBEDO = teinte; ROUGHNESS = 0.9; SPECULAR = 0.1; }
