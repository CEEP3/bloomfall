// Le hublot de la citerne de Pousse : l'eau qu'il lui reste, avec des vagues quand il bouge.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float niveau = 1.0;
uniform float remous = 0.0;
varying vec2 lieu;
void vertex() { lieu = VERTEX.xz; }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float r = length(p);
	if (r > 1.0) { discard; }
	float h = mix(-0.95, 0.80, niveau) + (sin(p.x * 5.0 + TIME * 5.0) * 0.05 + sin(p.x * 9.0 - TIME * 7.0) * 0.02) * (0.35 + remous);
	float eau = smoothstep(-0.03, 0.03, h - p.y);
	vec3 c = mix(vec3(0.05, 0.09, 0.12), mix(vec3(0.03, 0.24, 0.52), vec3(0.10, 0.55, 0.85), clamp(p.y * 0.5 + 0.5, 0.0, 1.0)), eau);
	c += vec3(0.45, 0.75, 0.9) * (1.0 - smoothstep(0.0, 0.07, abs(h - p.y))) * 0.8;
	vec2 b = fract(p * vec2(3.0, 2.0) + vec2(0.0, -TIME * 0.5)) - 0.5;
	c += vec3(0.25) * eau * (1.0 - smoothstep(0.05, 0.09, length(b))) * remous;
	c += vec3(0.7) * (1.0 - smoothstep(0.10, 0.16, length((p - vec2(-0.42, 0.45)) * vec2(1.0, 1.6))));       // le reflet du verre
	c *= 1.0 - 0.45 * smoothstep(0.75, 1.0, r);
	ALBEDO = c;
}
