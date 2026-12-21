// Le visage de Pousse : deux yeux lumineux sur un écran. humeur : 0 calme, 1 content (yeux en arc), 2 surpris.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float humeur = 0.0;
uniform vec2 regard = vec2(0.0);
uniform vec3 couleur : source_color = vec3(0.45, 1.0, 0.78);
float boite(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -1.0) - regard * 0.08;
	float cligne = smoothstep(0.0, 0.06, abs(fract(TIME * 0.23) - 0.5)) * smoothstep(0.0, 0.05, abs(fract(TIME * 0.11 + 0.3) - 0.5));
	vec2 o = vec2(abs(p.x) - 0.40, p.y - 0.02);
	float content = clamp(humeur, 0.0, 1.0) * (1.0 - clamp(humeur - 1.0, 0.0, 1.0));
	float grand = clamp(humeur - 1.0, 0.0, 1.0);
	float rond = boite(o, vec2(0.135 + grand * 0.03, (0.21 + grand * 0.05) * max(cligne, 0.10)), 0.12);
	float arc = abs(length(o + vec2(0.0, 0.10)) - 0.17) - 0.045;
	arc = max(arc, -(o.y + 0.02));
	float d = mix(rond, arc, step(0.5, content));
	float bouche = max(abs(length(p + vec2(0.0, 0.05)) - 0.13) - 0.022, p.y + 0.12);
	bouche = mix(bouche, length((p + vec2(0.0, 0.24)) * vec2(1.0, 1.0)) - 0.05, step(0.5, grand));
	d = min(d, bouche);
	float net = fwidth(d);
	float trait = 1.0 - smoothstep(-net, net, d);
	float ligne = 0.88 + 0.12 * step(0.5, fract(UV.y * 22.0));
	ALBEDO = vec3(0.012, 0.022, 0.030) + couleur * (trait * ligne * 1.25 + exp(-max(d, 0.0) * 14.0) * 0.16);
}
