// Le sol d'une face du globe. `vie` : une image de 256 x 256, une case = un point (rouge : vie, vert : eau).
shader_type spatial;
render_mode diffuse_lambert;
#include "res://shaders/pre.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform sampler2D detail : filter_linear_mipmap, repeat_enable;     // r : terre, v : roche, b : pinceau
uniform sampler2D relief : filter_linear_mipmap, repeat_enable;     // rv : terre, ba : roche
uniform sampler2D vie : filter_linear, repeat_disable;
uniform sampler2D terrain : filter_linear, repeat_disable;        // 64 x 64 (rouge : cendre épaisse, vert : glace, les deux : cendre profonde)
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;     // bruit précalculé : bien moins cher
uniform sampler2D cailloux : filter_linear_mipmap, repeat_enable;  // fabriquée au lancement (rendu.gd) : rv = pente, b = hauteur, a = grain
uniform sampler2D miroir : source_color, filter_linear, repeat_disable;     // la scène vue dans le plan du sol
uniform float miroir_force = 0.0;
uniform vec3 pousse = vec3(0.0);        // où est Pousse
uniform float rayon = 0.0;              // le cercle dessiné au sol (0 = aucun)
uniform vec3 couleur_cercle : source_color = vec3(0.55, 0.85, 1.0);
uniform float force_cercle = 0.4;
uniform vec3 source = vec3(0.0, 1.0, 0.0);   // la fin : le vert part de l'Arbre-Monde et gagne tout le globe
uniform float onde = 2.0;               // cosinus de l'angle déjà gagné (2 = rien)
varying vec3 lieu;
varying vec2 mont;                      // x : raideur de la pente (0 = plat), y : hauteur au-dessus du niveau moyen
uniform vec3 cendre : source_color = vec3(0.44, 0.40, 0.37);
uniform vec3 cendre2 : source_color = vec3(0.31, 0.30, 0.31);
uniform vec3 terre : source_color = vec3(0.33, 0.23, 0.15);

void vertex() {
	lieu = VERTEX;
	float droit = clamp(dot(normalize(NORMAL), normalize(VERTEX)), 0.05, 1.0);
	mont = vec2(sqrt(1.0 - droit * droit) / droit, length(VERTEX) - 300.0);
}

void fragment() {
	float grand = texture(grain, UV * 2.0).r;
	float moyen = texture(grain, UV * 13.0).r;
	float fin = texture(grain, UV * 61.0).r;
	vec2 uv = clamp(UV, vec2(0.5 / 256.0), vec2(1.0 - 0.5 / 256.0));
	vec2 ve = texture(vie, uv).rg;
	float v = ve.r;
	float loin = dot(normalize(lieu), source);
	float gagne = onde > 1.5 ? 0.0 : smoothstep(onde - 0.004, onde + 0.02, loin + (texture(grain, UV * 5.0).r - 0.5) * 0.06);
	v = max(v, gagne);
	ve.g *= 1.0 - gagne;
	float mouille = smoothstep(0.02, 0.45, ve.g + (fin - 0.5) * 0.12 * step(0.01, ve.g));
	// Le bruit casse le bord des cases : la verdure avance en taches naturelles.
	float vb = clamp(v + (fin - 0.5) * 0.45 * smoothstep(0.0, 0.15, v) * (1.0 - smoothstep(0.85, 1.0, v)), 0.0, 1.0);
	vec3 c = mix(cendre2, cendre, clamp(grand * 0.8 + moyen * 0.4, 0.0, 1.0)) * (0.88 + 0.2 * fin);
	vec2 te = texture(terrain, clamp(UV, vec2(0.5 / 64.0), vec2(1.0 - 0.5 / 64.0))).rg;
	float fond = smoothstep(0.52, 0.80, min(te.r, te.g) + (moyen - 0.5) * 0.35) * (1.0 - gagne);
	te -= vec2(min(te.r, te.g));             // le bord des plaques n'est ni de la glace, ni de la croûte
	float epais = smoothstep(0.38, 0.62, te.r + (moyen - 0.5) * 0.5);
	te *= 1.0 - gagne;
	epais *= 1.0 - gagne;
	float glace = smoothstep(0.42, 0.58, te.g + (moyen - 0.5) * 0.5);
	// La cendre épaisse : des dunes sombres et ridées.
	float rides = 0.5 + 0.5 * sin((UV.x * 1.3 + UV.y) * 330.0 + moyen * 14.0);
	float espace = smoothstep(140.0, 420.0, -VERTEX.z);      // de très loin : des teintes plus douces, sans rides
	c = mix(c, mix(vec3(0.115, 0.10, 0.125), vec3(0.20, 0.175, 0.20), mix(rides * 0.7 + fin * 0.3, 0.75, espace)), epais * (1.0 - 0.52 * espace));
	c = mix(c, mix(vec3(0.085, 0.045, 0.075), vec3(0.17, 0.085, 0.12), clamp(grand * 0.7 + fin * 0.5, 0.0, 1.0)), fond * (1.0 - 0.35 * espace));
	// Le grain peint de la roche et de la terre, à deux échelles pour ne pas voir la répétition.
	vec3 de = texture(detail, UV * 97.0).rgb;
	vec3 de2 = texture(detail, UV.yx * 31.0).rgb;
	float roche = de.g * 1.3 + de2.g * 1.7;
	c *= 0.22 + 0.62 * roche;
	// Matière fabriquée par calcul, à deux tailles : la cendre se craquelle en plaques, la terre est semée de cailloux.
	vec4 plaques = vec4(0.5), graviers = vec4(0.5);
	float pres = finesse * (1.0 - smoothstep(45.0, 130.0, -VERTEX.z));
	if (pres > 0.0) {
		plaques = texture(cailloux, UV * 23.0 + (moyen - 0.5) * 0.05);
		graviers = texture(cailloux, UV.yx * 171.0);
	}
	float creux = smoothstep(0.0, 0.16, plaques.b);          // 0 au fond d'une fissure
	float semis = smoothstep(0.42, 0.62, grand * 0.5 + plaques.a * 0.5);   // les cailloux vont par nappes
	c *= mix(1.0, (0.50 + 0.50 * creux) * mix(1.0, 0.72 + 0.62 * graviers.b, semis), pres * (1.0 - glace));
	float nue = smoothstep(0.02, 0.35, vb);
	c = mix(c, terre * (0.35 + 1.7 * de.r) * (0.8 + 0.5 * de2.b) * mix(1.0, 0.55 + 0.62 * graviers.b, pres * 0.8), nue);
	float pre = smoothstep(0.4, 0.8, vb + (de.r - 0.4) * 0.5 * (1.0 - smoothstep(0.7, 0.95, v)));
	c = mix(c, couleur_pre(grand, moyen) * (0.80 + 0.35 * de2.b), pre);
	// La montagne : la roche nue où c'est raide, en couches usées, un peu de mousse là où la vie est revenue ; du givre en haut.
	float raide = smoothstep(0.42, 0.74, mont.x + (moyen - 0.5) * 0.35) * (1.0 - espace * 0.4);
	float couches = 0.5 + 0.5 * sin(mont.y * 2.1 + grand * 9.0 + moyen * 3.0);
	vec3 pierre = mix(vec3(0.200, 0.170, 0.155), vec3(0.330, 0.285, 0.245), couches * 0.55 + fin * 0.45) * (0.45 + 0.42 * roche);
	pierre = mix(pierre, pierre * vec3(0.80, 1.02, 0.56), pre * (0.35 + 0.4 * fin));
	c = mix(c, pierre, raide);
	float givre = smoothstep(24.0, 33.0, mont.y + (moyen - 0.5) * 12.0) * (1.0 - raide * 0.75) * (1.0 - smoothstep(0.05, 0.5, vb));
	c = mix(c, vec3(0.70, 0.76, 0.82) * (0.82 + 0.3 * fin), givre * 0.85);
	pre *= 1.0 - raide * 0.8;
	float fissure = 1.0 - smoothstep(0.0, 0.05, abs(moyen - 0.5));
	c = mix(c, mix(vec3(0.34, 0.55, 0.70), vec3(0.55, 0.74, 0.84), grand * 0.6 + fin * 0.4) * (1.0 - 0.28 * fissure * (1.0 - espace)), glace * (1.0 - 0.35 * espace));
	// La terre mouillée fonce tout de suite, bien avant que l'herbe sorte.
	c = mix(c, c * vec3(0.40, 0.42, 0.50), mouille * (1.0 - 0.75 * smoothstep(0.4, 0.9, v)));
	if (rayon > 0.0) {
		float d = distance(lieu, pousse);
		float trait = 1.0 - smoothstep(0.06, 0.16, abs(d - rayon));
		float dedans = 1.0 - smoothstep(rayon - 0.1, rayon, d);
		c = mix(c, couleur_cercle, clamp(trait * force_cercle * 1.6 + dedans * force_cercle * 0.14, 0.0, 1.0));
	}
	// Les flaques : dans les creux de la terre gorgée d'eau, jamais sous l'herbe.
	float flaque = finesse * (1.0 - smoothstep(0.12, 0.30, mont.x)) * smoothstep(0.55, 0.85, mouille) * smoothstep(0.50, 0.40, moyen + (fin - 0.5) * 0.12) * (1.0 - pre) * (1.0 - glace) * (1.0 - espace);
	c = mix(c, c * 0.45, flaque);
	ALBEDO = c;
	EMISSION = vec3(0.45, 1.0, 0.55) * gagne * (1.0 - smoothstep(0.02, 0.16, loin - onde)) * 0.75;
	// La cendre profonde couve encore : de fines veines de braise.
	float veine = 1.0 - smoothstep(0.0, 0.028, abs(texture(grain, UV * 9.0).r - 0.5));
	EMISSION += vec3(1.0, 0.30, 0.08) * veine * fond * (0.35 + 0.25 * sin(TIME * 0.7 + grand * 12.0)) * (1.0 - 0.6 * espace);
	// Le relief : la lumière accroche les cailloux et les plis de la cendre.
	vec4 re = texture(relief, UV * 97.0) * 2.0 - 1.0;
	vec4 re2 = texture(relief, UV.yx * 31.0) * 2.0 - 1.0;
	vec2 bosse = mix(re.ba * 0.9 + re2.ab * 1.1, re.rg * 1.2, nue) * (1.0 - pre * 0.85) * (1.0 - glace * 0.7);
	bosse *= 1.0 - smoothstep(60.0, 160.0, -VERTEX.z);
	bosse *= 1.0 + 0.5 * finesse;
	bosse -= ((plaques.rg - 0.5) * 2.2 * (1.0 - nue) + (graviers.gr - 0.5) * 2.6 * max(semis, nue)) * pres * (1.0 - pre) * (1.0 - glace);
	bosse *= 1.0 - flaque;
	NORMAL = bosseler(NORMAL, VERTEX, UV, bosse * 0.75);
	// La rugosité : la cendre est mate, la pierre un peu moins, la terre mouillée luit, la glace et les flaques sont des miroirs.
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (finesse > 0.0) {
		float lisse = mix(0.03 + 0.12 * graviers.b * semis, 0.55 + 0.15 * de.r, mouille * (1.0 - pre * 0.8));
		lisse = mix(lisse, 0.80 - 0.25 * fissure - 0.2 * fin, glace);
		lisse = mix(lisse, 0.95, flaque);
		ROUGHNESS = 1.0 - lisse * (1.0 - 0.7 * espace);
		SPECULAR = 0.5 * smoothstep(0.08, 0.35, lisse) * (1.0 - espace);
		AO = mix(1.0, 0.55 + 0.45 * creux, pres * (1.0 - nue));
		float net = max(flaque, glace * 0.5) * miroir_force;
		if (net > 0.01) {
			vec2 ride = flaque * vec2(sin(TIME * 1.9 + lieu.x * 5.0 + lieu.z * 3.0), cos(TIME * 1.6 + lieu.y * 4.0 - lieu.z * 5.0)) * 0.0025 + bosse * 0.004;
			float rase = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
			float part = net * (0.42 + 0.52 * rase);
			EMISSION += texture(miroir, vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + ride).rgb * part;
			ALBEDO *= 1.0 - part;
			SPECULAR *= 1.0 - net;
		}
	}
}
