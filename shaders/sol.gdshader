// Le sol d'une face du globe. `vie` : une image de 256 x (6 x 256), une case = un point, les 6 faces empilées.
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D vie : filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;     // bruit précalculé : bien moins cher
uniform float face = 0.0;
uniform vec3 pousse = vec3(0.0);        // où est Pousse
uniform float rayon = 0.0;              // le cercle dessiné au sol (0 = aucun)
uniform vec3 couleur_cercle : source_color = vec3(0.55, 0.85, 1.0);
uniform float force_cercle = 0.4;
varying vec3 lieu;
uniform vec3 cendre : source_color = vec3(0.45, 0.43, 0.42);
uniform vec3 cendre2 : source_color = vec3(0.31, 0.30, 0.31);
uniform vec3 terre : source_color = vec3(0.33, 0.23, 0.15);
uniform vec3 herbe : source_color = vec3(0.27, 0.46, 0.19);
uniform vec3 herbe2 : source_color = vec3(0.40, 0.57, 0.24);

void vertex() { lieu = VERTEX; }

void fragment() {
	float grand = texture(grain, UV * 2.0).r;
	float moyen = texture(grain, UV * 13.0).r;
	float fin = texture(grain, UV * 61.0).r;
	vec2 uv = clamp(UV, vec2(0.5 / 256.0), vec2(1.0 - 0.5 / 256.0));
	vec2 ve = texture(vie, vec2(uv.x, (uv.y + face) / 6.0)).rg;
	float v = ve.r;
	float mouille = smoothstep(0.02, 0.45, ve.g + (fin - 0.5) * 0.12 * step(0.01, ve.g));
	// Le bruit casse le bord des cases : la verdure avance en taches naturelles.
	float vb = clamp(v + (fin - 0.5) * 0.45 * smoothstep(0.0, 0.15, v) * (1.0 - smoothstep(0.85, 1.0, v)), 0.0, 1.0);
	vec3 c = mix(cendre2, cendre, clamp(grand * 0.8 + moyen * 0.4, 0.0, 1.0)) * (0.88 + 0.2 * fin);
	c = mix(c, terre * (0.8 + 0.4 * fin), smoothstep(0.02, 0.35, vb));
	c = mix(c, mix(herbe, herbe2, moyen) * (0.85 + 0.25 * fin), smoothstep(0.4, 0.8, vb));
	// La terre mouillée fonce tout de suite, bien avant que l'herbe sorte.
	c = mix(c, c * vec3(0.40, 0.42, 0.50), mouille * (1.0 - 0.75 * smoothstep(0.4, 0.9, v)));
	if (rayon > 0.0) {
		float d = distance(lieu, pousse);
		float trait = 1.0 - smoothstep(0.06, 0.16, abs(d - rayon));
		float dedans = 1.0 - smoothstep(rayon - 0.1, rayon, d);
		c = mix(c, couleur_cercle, clamp(trait * force_cercle * 1.6 + dedans * force_cercle * 0.14, 0.0, 1.0));
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
