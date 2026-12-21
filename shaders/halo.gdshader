// La flaque de lumière au pied d'une lampe, le soir.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
uniform float nuit = 0.0;
void fragment() {
	float d = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	ALBEDO = vec3(1.0, 0.66, 0.28);
	ALPHA = d * d * nuit * 0.95;
}
