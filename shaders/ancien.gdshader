// La silhouette d'un ancien jardinier : un souvenir de lumière, assez dense pour se voir en plein jour.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_opaque, shadows_disabled;
varying float haut;
void vertex() {
	haut = VERTEX.y;
	VERTEX.x += 0.010 * sin(VERTEX.y * 9.0 + TIME * 3.0);
}
void fragment() {
	float bord = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.4);
	float trame = 0.86 + 0.14 * sin(haut * 95.0 - TIME * 6.0);
	float yeux = step(0.5, UV2.y);
	ALBEDO = mix(vec3(0.02, 0.30, 0.34), vec3(0.45, 1.0, 0.90), clamp(0.32 + bord * 1.0, 0.0, 1.0)) * trame * 1.45;
	ALPHA = clamp(0.62 + 0.4 * bord, 0.0, 0.95) * smoothstep(-0.05, 0.7, haut);
}
