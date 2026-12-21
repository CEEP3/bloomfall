// Ce qui flotte dans l'air autour de Pousse : flocons de cendre sur la planète morte, pollen doré quand elle revit.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
uniform vec3 centre = vec3(0.0);
uniform vec3 haut = vec3(0.0, 1.0, 0.0);
uniform float vivant = 0.0;
const float COTE = 36.0;
varying float eclat;
void vertex() {
	vec3 g = INSTANCE_CUSTOM.xyz * COTE;
	float f = INSTANCE_CUSTOM.w * 6.28;
	g -= haut * TIME * mix(0.55, -0.18, vivant);
	g += vec3(sin(TIME * 0.5 + f), cos(TIME * 0.43 + f * 2.0), sin(TIME * 0.37 + f * 3.0)) * 0.9;
	vec3 p = centre + mod(g - centre, COTE) - COTE * 0.5;
	float loin = length(p - centre) / (COTE * 0.5);
	float t = mix(0.045, 0.035, vivant) * (0.6 + INSTANCE_CUSTOM.w) * (1.0 - smoothstep(0.7, 1.0, loin));
	vec3 v = (VIEW_MATRIX * vec4(p, 1.0)).xyz + VERTEX * t;
	if (v.z > -7.0) { v.z = 10.0; }          // rien devant la caméra
	eclat = 0.75 + 0.25 * sin(TIME * 2.0 + f * 5.0);
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}
void fragment() {
	if (length(UV - 0.5) > 0.5) { discard; }
	ALBEDO = mix(vec3(0.62, 0.58, 0.55), vec3(1.0, 0.85, 0.42), vivant) * eclat; }
