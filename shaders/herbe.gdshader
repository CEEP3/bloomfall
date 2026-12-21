// Brins d'herbe. Posés une seule fois ; la carte graphique lit la vie de leur case et les fait grandir elle-même.
// INSTANCE_CUSTOM.xy : la case dans l'image `vie`, en points (des entiers, stockés sur 16 bits).
// Le pied du brin a exactement la couleur du sol : l'herbe et la terre ne font qu'un tapis.
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D vie : filter_nearest, repeat_disable;
uniform sampler2D grain : filter_linear, repeat_enable;
uniform float hauteur = 0.8;
uniform float seuil = 0.45;             // vie à partir de laquelle ça sort de terre
varying vec3 teinte;
varying vec3 debout;
#include "res://shaders/pre.gdshaderinc"
void vertex() {
	float v = texelFetch(vie, ivec2(INSTANCE_CUSTOM.xy + 0.5), 0).r;
	float pousse = clamp((v - seuil) / (1.0 - seuil), 0.0, 1.0);
	float t = clamp(VERTEX.y / hauteur, 0.0, 1.0);
	vec2 uv = (INSTANCE_CUSTOM.xy + 0.5) / 256.0;
	float haute = textureLod(grain, uv * 7.0, 0.0).r;            // des zones d'herbe haute, d'autres rases
	VERTEX *= v > seuil ? mix(0.15, 1.0, pousse) * mix(0.50, 1.12, smoothstep(0.3, 0.7, haute)) : 0.0;
	float phase = INSTANCE_CUSTOM.z * 6.28;
	vec3 lieu = MODEL_MATRIX[3].xyz;
	float rafale = 0.5 + 0.5 * sin(dot(lieu, vec3(0.13, 0.11, 0.17)) - TIME * 1.5);     // le vent passe en vagues sur le pré
	VERTEX.x += (sin(TIME * 1.8 + phase) * 0.08 + rafale * 0.16) * t * t * pousse;
	VERTEX.z += (cos(TIME * 1.3 + phase * 1.4) * 0.06 + rafale * 0.09) * t * t * pousse;
	debout = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 sol = couleur_pre(textureLod(grain, uv * 2.0, 0.0).r, textureLod(grain, uv * 13.0, 0.0).r);
	vec3 bout = sol * vec3(1.65, 1.45, 1.10) + vec3(0.05, 0.05, 0.0) * INSTANCE_CUSTOM.z + rafale * vec3(0.02, 0.03, 0.005);
	teinte = mix(sol * 0.72, bout, t * t * 0.6 + t * 0.4);
}
void fragment() { NORMAL = debout; ALBEDO = teinte; ROUGHNESS = 1.0; }
