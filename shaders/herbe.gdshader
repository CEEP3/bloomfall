// Brins d'herbe et fleurs. Les brins sont posés une seule fois ; la carte graphique lit la vie de leur case
// et les fait grandir elle-même. INSTANCE_CUSTOM.xy : la case dans l'image `vie`, en points
// (des entiers, car ces nombres sont stockés sur 16 bits).
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert, shadows_disabled;
uniform sampler2D vie : filter_nearest, repeat_disable;
uniform float hauteur = 0.8;
uniform float seuil = 0.45;             // vie à partir de laquelle ça sort de terre
varying vec3 teinte;
varying vec3 debout;
void vertex() {
	float v = texelFetch(vie, ivec2(INSTANCE_CUSTOM.xy + 0.5), 0).r;
	float pousse = clamp((v - seuil) / (1.0 - seuil), 0.0, 1.0);
	float t = clamp(VERTEX.y / hauteur, 0.0, 1.0);
	VERTEX *= v > seuil ? mix(0.15, 1.0, pousse) : 0.0;
	float phase = INSTANCE_CUSTOM.z * 6.28;
	VERTEX.x += sin(TIME * 1.8 + phase) * 0.13 * t * t * pousse;
	VERTEX.z += cos(TIME * 1.3 + phase * 1.4) * 0.09 * t * t * pousse;
	debout = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	teinte = COLOR.rgb * mix(0.75, 1.35, t);
}
void fragment() { NORMAL = debout; ALBEDO = teinte; ROUGHNESS = 1.0; }
