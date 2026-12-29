// Le soir, la lumière d'une lampe se voit dans l'air : un cône très doux sous l'ampoule.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform float nuit = 0.0;
global uniform float finesse;
void fragment() {
	float bord = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = vec3(1.0, 0.70, 0.36);
	ALPHA = bord * bord * (1.0 - UV.y) * (1.0 - UV.y) * nuit * 0.30 * finesse * smoothstep(2.0, 6.0, -VERTEX.z);
}
