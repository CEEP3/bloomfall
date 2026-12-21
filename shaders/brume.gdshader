// Une bouffée de brume : ronde, douce au bord, qui s'efface en vieillissant. INSTANCE_CUSTOM.x : force.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
varying flat float force;
void vertex() { force = INSTANCE_CUSTOM.x; }
void fragment() {
	float d = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = vec3(0.86, 0.95, 1.0);
	ALPHA = d * d * force;
}
