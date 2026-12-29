// Arbres, fleurs, rochers : deux images (écorce ou pierre, feuilles ou fleurs), teintées en dégradé, une lumière
// douce qui traverse les feuilles, un peu de vent. Couleur des sommets : voir outils/fabrique.gd.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/relief.gdshaderinc"
uniform sampler2D image0 : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D image1 : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D relief0 : filter_linear_mipmap, repeat_enable;    // la pente de image0, calculée au lancement
uniform float creuse = 0.0;             // force de ce relief (0 = pas d'image)
uniform sampler2D vie : filter_nearest, repeat_disable;
uniform vec3 bas0 : source_color = vec3(1.0);
uniform vec3 haut0 : source_color = vec3(1.0);
uniform vec3 bas1 : source_color = vec3(1.0);
uniform vec3 haut1 : source_color = vec3(1.0);
uniform vec3 fruit : source_color = vec3(0.85, 0.12, 0.08);
uniform float lueur = 0.0;              // les fruits brillent (cristaux)
uniform float ecorce_claire = 0.0;      // 1 = bouleau
uniform float varie = 0.0;              // écart de teinte d'un arbre à l'autre
uniform float vent = 0.0;
uniform float efface = 0.0;             // 1 = devient transparent devant la caméra
uniform int suit = 0;                   // 1 : pousse avec la vie du sol, 2 : disparaît avec elle, 3 : pierre qui verdit
varying vec3 sommet;
varying float vivant;
varying float sombre;                   // les blocs des montagnes, plus foncés que les pierres des plaines
varying float ecart;
varying flat float feuille;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	ecart = fract(sin(dot(floor(o * 7.0), vec3(12.99, 78.23, 37.72))) * 43758.5453);
	vivant = 1.0;
	sombre = suit == 3 ? INSTANCE_CUSTOM.z : 0.0;
	if (suit > 0) {
		vivant = texelFetch(vie, ivec2(INSTANCE_CUSTOM.xy + 0.5), 0).r;
		if (suit == 1) { VERTEX *= smoothstep(0.75, 1.0, vivant); }
		if (suit == 2) { VERTEX *= 1.0 - smoothstep(0.35, 0.8, vivant); }
	}
	float f = vent * COLOR.a;
	float phase = dot(o, vec3(0.31, 0.17, 0.23));
	VERTEX.x += (sin(TIME * 1.1 + phase) + 0.35 * sin(TIME * 2.9 + VERTEX.z * 1.6 + VERTEX.y + phase)) * f;
	VERTEX.z += (cos(TIME * 0.9 + phase) + 0.35 * cos(TIME * 2.6 + VERTEX.x * 1.4 + phase)) * f * 0.7;
	sommet = COLOR.rgb;
	feuille = COLOR.g > 0.75 ? 1.0 : 0.0;
}
void fragment() {
	if (efface > 0.5) {
		float seuil = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (smoothstep(5.0, 8.0, -VERTEX.z) < seuil) { discard; }
	}
	vec3 c;
	float lisse = 0.0;
	if (sommet.g > 0.75) {
		vec4 t = texture(image1, UV);
		// Bord net à toutes les distances, sans que les feuilles maigrissent au loin.
		if ((t.a - 0.4) / max(fwidth(t.a), 0.0001) + 0.5 < 0.5) { discard; }
		vec3 h = mix(bas1, haut1, clamp(sommet.r + (sommet.b - 0.5) * 0.35, 0.0, 1.0));
		h = mix(h, h.grb * vec3(1.5, 0.8, 0.8), varie * (ecart - 0.25) * 0.5);
		c = t.rgb * h * (0.9 + 0.2 * sommet.b);
		if (!FRONT_FACING) { NORMAL = -NORMAL; }
		AO = 0.55 + 0.45 * sommet.r;         // le cœur du feuillage est plus sombre
	} else if (sommet.g > 0.25) {
		c = fruit * mix(0.6, 1.15, sommet.r);
		EMISSION = fruit * lueur * sommet.r;
		lisse = 0.55;
	} else {
		vec4 t = texture(image0, UV);
		if (t.a < 0.4) { discard; }
		float gris = dot(t.rgb, vec3(0.3, 0.6, 0.1));
		c = t.rgb * mix(bas0, haut0, sommet.r);
		if (ecorce_claire > 0.0) {
			float raies = step(0.80, fract(sin(floor(UV.y * 9.0) * 91.7 + floor(UV.x * 3.0) * 17.3) * 437.5)) * step(0.25, fract(UV.y * 9.0));
			c = mix(vec3(0.62, 0.60, 0.55) * (0.6 + 2.2 * gris), vec3(0.06, 0.05, 0.05), raies * 0.85) * mix(0.55, 1.0, sommet.r);
		}
		float pres = finesse * creuse * (1.0 - smoothstep(18.0, 45.0, -VERTEX.z));
		if (pres > 0.0) {                // l'écorce et la pierre ont du relief, et la pierre luit un peu dans ses bosses
			NORMAL = bosseler(NORMAL, VERTEX, UV, -(texture(relief0, UV).rg - 0.5) * 2.4 * pres);
			AO = mix(1.0, smoothstep(0.0, 0.35, gris), 0.5);
			lisse = 0.12 + 0.5 * gris;
		}
		if (suit == 3) {                 // dans la cendre, la pierre est grise et nue ; la mousse vient avec l'herbe
			c = mix(vec3(0.30, 0.27, 0.27) * (0.35 + 3.2 * gris), c * 1.25, smoothstep(0.5, 1.0, vivant));
			c *= 1.0 - sombre;
		}
	}
	ALBEDO = c;
	ROUGHNESS = 1.0 - lisse * finesse;
	SPECULAR = 0.4 * finesse * smoothstep(0.0, 0.2, lisse);
}
void light() {
	float l = dot(NORMAL, LIGHT);
	float doux = clamp((l + 0.35) / 1.35, 0.0, 1.0);
	DIFFUSE_LIGHT += (doux * doux * (ATTENUATION * 0.85 + 0.15)) * LIGHT_COLOR / PI;
	if (feuille > 0.5) {                     // la lumière traverse la feuille : jaune-vert de l'autre côté, plus fort à contre-jour
		float travers = clamp(-l, 0.0, 1.0) * 0.45 + pow(clamp(dot(VIEW, -LIGHT), 0.0, 1.0), 3.0) * 0.8;
		DIFFUSE_LIGHT += vec3(1.25, 1.15, 0.45) * travers * finesse * (ATTENUATION * 0.8 + 0.2) * LIGHT_COLOR / PI;
	} else if (ROUGHNESS < 0.95) {
		float e = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), mix(12.0, 60.0, 1.0 - ROUGHNESS));
		SPECULAR_LIGHT += e * (1.0 - ROUGHNESS) * ATTENUATION * LIGHT_COLOR * 0.16;
	}
}
