// Le verre des serres et des bulles : presque invisible de face, le ciel sur les bords, un peu de lumière le soir.
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
uniform float nuit = 0.0;
uniform float efface = 1.0;
varying vec3 haut;
void vertex() { haut = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz); }
void fragment() {
	if (efface > 0.5 && -VERTEX.z < 9.0) { discard; }
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	float rase = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 2.5);
	float reflet = smoothstep(0.80, 0.97, dot(reflect(-VIEW, n), normalize(haut + vec3(0.5, 0.0, 0.3))));
	ALBEDO = vec3(0.75, 0.92, 0.95);
	EMISSION = vec3(0.7, 0.9, 1.0) * (rase * 0.25 + reflet * 0.5) * (1.0 - nuit * 0.8) + vec3(1.0, 0.72, 0.35) * nuit * 0.25;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = clamp(0.10 + rase * 0.5 + reflet * 0.45 + nuit * 0.12, 0.0, 0.85);
}
