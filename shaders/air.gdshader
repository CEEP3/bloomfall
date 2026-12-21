// L'atmosphère vue de loin : un halo au bord du globe, gris puis bleu.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_front, shadows_disabled, fog_disabled;
uniform vec3 couleur : source_color = vec3(0.5, 0.5, 0.52);
uniform float force = 0.0;
void fragment() {
	float bord = clamp(-dot(NORMAL, VIEW), 0.0, 1.0);
	float b = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = couleur;
	ALPHA = pow(smoothstep(0.0, 0.5, b), 2.5) * force;
}
