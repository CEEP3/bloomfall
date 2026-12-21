// Les flammes des moteurs : un cône lumineux qui tremble et s'efface vers le bas. UV.y : 0 = tuyère, 1 = pointe.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
uniform float force = 1.0;
uniform vec3 couleur : source_color = vec3(1.0, 0.55, 0.18);
void vertex() {
	float t = TIME * 31.0 + VERTEX.x * 9.0;
	VERTEX.xz *= 1.0 + 0.16 * sin(t + VERTEX.y * 7.0) * UV.y;
	VERTEX.y *= force * (0.92 + 0.10 * sin(t * 1.3));
}
void fragment() {
	float bord = pow(abs(dot(normalize(NORMAL), VIEW)), 1.3);
	float corps = pow(1.0 - UV.y, 1.6);
	ALBEDO = mix(couleur, vec3(1.0, 0.93, 0.70), smoothstep(0.45, 0.95, corps * bord)) * 1.5;
	ALPHA = clamp(corps * bord * 1.7, 0.0, 0.95) * smoothstep(0.02, 0.3, force);
}
