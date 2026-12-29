// Le ciel qui éclaire, à grande étendue de lumière (« HDR ») : on ne le voit pas, mais les ombres et les reflets en viennent.
// Il change avec la planète : gris et lourd au début, bleu et blanc quand elle revit, orange le soir.
shader_type sky;
uniform vec3 horizon : source_color = vec3(0.68, 0.60, 0.54);
uniform vec3 zenith : source_color = vec3(0.36, 0.34, 0.36);
uniform vec3 nuage : source_color = vec3(1.0);
uniform vec3 sol : source_color = vec3(0.3);
uniform float vivant = 0.0;
uniform float nuit = 0.0;
uniform sampler2D grain : filter_linear, repeat_enable;
void sky() {
	vec3 d = EYEDIR;
	vec3 c = mix(horizon, zenith, smoothstep(0.0, 0.75, d.y));
	vec2 p = d.xz / (max(d.y, 0.0) + 0.22) * 0.16;
	float a = textureLod(grain, p, 0.0).r * 0.65 + textureLod(grain, p * 2.7, 0.0).r * 0.35;
	float couvert = smoothstep(mix(0.44, 0.52, vivant), 0.68, a) * smoothstep(0.0, 0.16, d.y);
	c = mix(c, nuage * mix(1.2, 2.0, vivant), couvert * 0.8);          // les nuages au soleil sont bien plus clairs que le ciel
	float s = max(dot(d, normalize(vec3(0.75, 0.62, 0.35))), 0.0);
	c += vec3(1.0, 0.88, 0.70) * (pow(s, 5.0) * 0.35 + pow(s, 60.0) * 6.0) * mix(1.0, 0.12, nuit);
	COLOR = mix(sol * 0.55, c, smoothstep(-0.12, 0.02, d.y));
}
