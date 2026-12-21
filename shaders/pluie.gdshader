// L'eau qui tombe d'un drone : des filets de gouttes qui filent vers le sol, dans un voile très léger.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
float h(float n) { return fract(sin(n * 91.7) * 4358.5); }
void fragment() {
	float u = UV.x * 170.0;
	float v = UV.y * 2.0;                    // 0 en haut, 1 en bas
	float n = h(floor(u));
	float filet = smoothstep(0.5, 0.15, abs(fract(u) - 0.5));
	float goutte = smoothstep(0.55, 1.0, fract(v * (2.6 + 2.0 * n) - TIME * (1.6 + n * 0.8) + n * 7.0) );
	float bord = smoothstep(0.0, 0.1, v) * smoothstep(1.0, 0.75, v);
	ALBEDO = vec3(0.72, 0.90, 1.0);
	ALPHA = (0.05 + 0.75 * filet * goutte) * bord;
}
