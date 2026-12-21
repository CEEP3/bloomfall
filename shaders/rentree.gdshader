// Le feu d'une capsule qui entre dans l'air : une traînée large et souple. Le cône pointe vers -y ; `long` : sa hauteur.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
uniform float long = 10.0;
uniform vec3 couleur : source_color = vec3(1.0, 0.45, 0.12);
varying float fin;                       // 0 = contre la capsule, 1 = la pointe
void vertex() {
	fin = clamp(0.5 - VERTEX.y / long, 0.0, 1.0);
	float t = TIME * 19.0 + fin * 9.0 + long;
	VERTEX.x += sin(t) * 0.5 * fin;
	VERTEX.z += cos(t * 0.8) * 0.5 * fin;
	VERTEX.xz *= 1.0 + 0.10 * sin(t * 1.7);
}
void fragment() {
	float bord = smoothstep(0.05, 0.9, abs(dot(normalize(NORMAL), VIEW)));
	ALBEDO = mix(vec3(1.0, 0.92, 0.66), couleur, smoothstep(0.0, 0.55, fin)) * 1.7;
	ALPHA = pow(1.0 - fin, 0.9) * bord * 0.85;
}
