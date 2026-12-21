// Le prochain véhicule, projeté en lumière sur sa place : il n'est pas encore construit.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
void fragment() {
	float bord = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	float trame = 0.75 + 0.25 * sin(FRAGCOORD.y * 1.3 - TIME * 5.0);
	ALBEDO = vec3(0.25, 0.95, 0.90) * (0.10 + 0.75 * bord) * trame;
}
