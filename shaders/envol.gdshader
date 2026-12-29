// Ce que le vent emporte quand la planète revit : pétales et feuilles le jour, lucioles le soir.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, fog_disabled;
uniform vec3 centre = vec3(0.0);
uniform vec3 haut = vec3(0.0, 1.0, 0.0);
uniform float vivant = 0.0;
uniform float nuit = 0.0;
const float COTE = 30.0;
varying flat float sorte;
varying flat float eclat;
void vertex() {
	vec4 g = INSTANCE_CUSTOM;
	float f = g.w * 6.28;
	sorte = step(0.5, fract(g.w * 7.0));     // la moitié sont des lucioles
	vec3 cote = normalize(cross(haut, vec3(0.31, 0.2, 0.93)));
	vec3 p = g.xyz * COTE;
	p += sorte > 0.5 ? vec3(sin(TIME * 0.7 + f), sin(TIME * 0.53 + f * 2.0), cos(TIME * 0.61 + f * 3.0)) * 1.4
		: (cote * 1.5 - haut * 0.55) * TIME + vec3(sin(TIME * 1.3 + f), cos(TIME * 1.1 + f), sin(TIME * 0.9 + f * 2.0)) * 0.5;
	vec3 e = mod(p - centre, COTE) - COTE * 0.5;
	float h = dot(e, haut);
	if (sorte > 0.5) { e -= haut * (h - (h / COTE * 3.0 + 0.0)); }          // les lucioles restent près de l'herbe
	float loin = length(e) / (COTE * 0.5);
	float present = sorte > 0.5 ? smoothstep(0.35, 0.8, nuit) : 1.0 - smoothstep(0.3, 0.7, nuit);
	present *= smoothstep(0.25, 0.8, vivant) * (1.0 - smoothstep(0.7, 1.0, loin)) * step(g.x + g.y * 0.3, 0.25 + vivant);
	float a = TIME * (1.0 + g.x * 2.0) + f;
	vec3 u = normalize(cote * cos(a) + haut * sin(a));
	vec3 w = normalize(cross(u, normalize(haut + cote * sin(a * 0.7))));
	eclat = 0.5 + 0.5 * sin(TIME * (1.5 + g.x) + f * 5.0);
	vec4 vue = VIEW_MATRIX * vec4(centre + e + (sorte > 0.5 ? vec3(0.0) : (u * VERTEX.x + w * VERTEX.y * 0.6) * 0.075 * present), 1.0);
	if (sorte > 0.5) { vue.xy += VERTEX.xy * 0.085 * present * (0.4 + eclat); }
	if (vue.z > -5.0 || present < 0.01) { vue.z = 10.0; }
	COLOR.rgb = sorte > 0.5 ? vec3(0.75, 1.0, 0.30) : (g.y < 0.4 ? vec3(0.95, 0.52, 0.62) : (g.y < 0.7 ? vec3(0.95, 0.88, 0.80) : vec3(0.42, 0.55, 0.12)));
	POSITION = PROJECTION_MATRIX * vue;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	if (r > (sorte > 0.5 ? 0.35 + 0.35 * eclat : 1.0)) { discard; }
	ALBEDO = COLOR.rgb * (sorte > 0.5 ? 1.2 + 1.4 * (1.0 - r) * eclat : 0.85);
}
