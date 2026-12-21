// Le sol d'une face du globe : la vie de chaque case est lue dans une petite image.
shader_type spatial;
uniform sampler2D vie : filter_linear, repeat_disable;
uniform vec3 cendre : source_color = vec3(0.45, 0.43, 0.42);
uniform vec3 cendre2 : source_color = vec3(0.31, 0.30, 0.31);
uniform vec3 terre : source_color = vec3(0.33, 0.23, 0.15);
uniform vec3 herbe : source_color = vec3(0.27, 0.46, 0.19);
uniform vec3 herbe2 : source_color = vec3(0.40, 0.57, 0.24);
varying vec3 lieu;

float h(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float bruit(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { lieu = VERTEX; }
void fragment() {
	float grand = bruit(lieu * 0.035);
	float moyen = bruit(lieu * 0.22);
	float fin = bruit(lieu * 1.3);
	// Le bruit casse le bord des cases : la verdure avance en taches naturelles.
	float v = texture(vie, UV).r;
	float vb = clamp(v + (fin - 0.5) * 0.35 * smoothstep(0.0, 0.15, v) * (1.0 - smoothstep(0.85, 1.0, v)), 0.0, 1.0);
	vec3 c = mix(cendre2, cendre, clamp(grand * 0.8 + moyen * 0.4, 0.0, 1.0)) * (0.88 + 0.2 * fin);
	c = mix(c, terre * (0.8 + 0.4 * fin), smoothstep(0.02, 0.35, vb));
	c = mix(c, mix(herbe, herbe2, moyen) * (0.85 + 0.25 * fin), smoothstep(0.4, 0.8, vb));
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
