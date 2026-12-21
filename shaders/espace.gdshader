// Ce qu'on voit par le grand hublot du QG : les étoiles, la planète qui reverdit et le Semeur en orbite.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float vie = 0.0;
uniform float dedans = 0.0;             // 1 = on regarde depuis le Semeur : on ne le voit pas
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec3 c = mix(vec3(0.010, 0.016, 0.045), vec3(0.055, 0.045, 0.11), smoothstep(-0.8, 0.9, p.x + p.y * 0.5));
	vec2 g = p * 15.0 + vec2(TIME * 0.02, 0.0);
	vec2 q = floor(g);
	float e = h(q);
	vec2 o = vec2(h(q + 3.1), h(q + 7.7)) * 0.7 + 0.15;
	c += step(0.62, e) * smoothstep(0.11, 0.0, length(fract(g) - o)) * (0.6 + 0.4 * sin(TIME * (1.0 + e * 2.0) + e * 40.0));
	vec2 m = p - vec2(-0.10, 0.92);
	float d = length(m);
	vec3 n = vec3(m / 0.95, sqrt(max(0.0, 1.0 - d * d / 0.9)));
	float tache = 0.5 + 0.5 * sin(n.x * 9.0 + TIME * 0.02 + 2.0 * sin(n.y * 7.0));
	vec3 sol = mix(vec3(0.42, 0.35, 0.31), vec3(0.24, 0.48, 0.16), smoothstep(1.0 - vie, 1.25 - vie, tache + 0.1));
	c = mix(c, sol * (0.25 + 0.9 * max(0.0, dot(normalize(n), normalize(vec3(0.6, -0.6, 0.5))))), smoothstep(0.95, 0.94, d));
	c += mix(vec3(0.75, 0.55, 0.45), vec3(0.35, 0.65, 1.0), min(1.0, vie * 3.0)) * smoothstep(1.12, 0.95, d) * step(0.945, d) * 0.6;
	vec2 s = p - vec2(0.42 + 0.05 * sin(TIME * 0.1), -0.32);          // le Semeur
	s = mat2(vec2(0.94, 0.34), vec2(-0.34, 0.94)) * s;
	float corps = smoothstep(0.004, -0.004, max(abs(s.y) - 0.035, abs(s.x) - 0.19));
	float anneau = smoothstep(0.012, 0.0, abs(length(s * vec2(2.6, 1.0)) - 0.13));
	c = mix(c, vec3(0.90, 0.90, 0.86), max(corps, anneau) * (1.0 - dedans));
	c += (1.0 - dedans) * vec3(1.0, 0.6, 0.25) * smoothstep(0.05, 0.0, length(s - vec2(-0.21, 0.0)));
	ALBEDO = c;
}
