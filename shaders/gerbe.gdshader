// Les éclaboussures là où l'eau de l'arrosoir touche terre : de petites couronnes de gouttes. Mêmes réglages que jet.gdshader.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform float rayon = 2.2;
uniform float devant = 3.0;
uniform float sol = 0.0;
uniform float force = 0.0;
uniform vec3 couleur : source_color = vec3(0.78, 0.92, 1.0);
void vertex() {
	float t = TIME * 2.2 + INSTANCE_CUSTOM.z;
	float n = floor(t);
	t -= n;
	vec2 h = fract(sin(vec2(n * 12.99 + INSTANCE_CUSTOM.x * 91.0, n * 78.23 + INSTANCE_CUSTOM.y * 37.0)) * 43758.5453);
	float a = h.x * 6.2832;
	vec2 chute = vec2(cos(a), sin(a)) * sqrt(h.y) * rayon;
	vec3 p = vec3(chute.x, 0.0, -devant + chute.y);
	p.y = -sol - dot(p.xz, p.xz) / 600.0;
	float b = INSTANCE_CUSTOM.w * 6.2832;
	p += vec3(cos(b) * 0.42 * t, 0.05 + 1.5 * t * (1.0 - t), sin(b) * 0.42 * t);
	VERTEX = p + VERTEX * (1.0 - t * 0.6) * step(0.05, force);
}
void fragment() { if (length(UV - 0.5) > 0.5) { discard; } ALBEDO = couleur; }
