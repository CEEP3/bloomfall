// Le flou de mouvement : l'image glisse un peu dans le sens où la vue tourne. Chaque point est replacé là où il était
// à l'image d'avant ; le sol est une boule, ce qui évite de lire la profondeur. Pousse, lui, reste net.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D ecran : hint_screen_texture, filter_linear, repeat_disable;
uniform mat3 base = mat3(1.0);           // la caméra maintenant
uniform mat3 avant = mat3(1.0);          // la caméra à l'image d'avant
uniform vec3 oeil = vec3(0.0);
uniform vec3 oeil_avant = vec3(0.0);
uniform vec2 ouverture = vec2(1.0);      // tangente des demi-angles
uniform float rayon = 300.0;
uniform float force = 0.5;
uniform vec3 perso = vec3(0.5, 0.5, 0.1);   // sa place à l'écran et sa taille
void fragment() {
	vec2 ici = vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y) * 2.0 - 1.0;
	vec3 r = normalize(base * vec3(ici * ouverture, -1.0));
	float b = dot(oeil, r);
	float d = b * b - dot(oeil, oeil) + rayon * rayon;
	float t = d > 0.0 ? -b - sqrt(d) : 200.0;
	t = t > 0.0 ? min(t, 200.0) : 200.0;
	vec3 q = (oeil + r * t - oeil_avant) * avant;
	vec2 la = q.z < -0.05 ? q.xy / -q.z / ouverture : ici;
	vec2 v = (la - ici) * vec2(0.5, -0.5) * force;
	v *= min(1.0, 0.030 / max(length(v), 1e-5));
	float proportion = ouverture.x / ouverture.y;
	v *= smoothstep(perso.z, perso.z * 2.6, length((SCREEN_UV - perso.xy) * vec2(proportion, 1.0)));
	vec3 c = vec3(0.0);
	float grille = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	for (int k = 0; k < 7; k++) { c += textureLod(ecran, SCREEN_UV + v * ((float(k) + grille) / 6.0 - 0.5), 0.0).rgb; }
	COLOR = vec4(c / 7.0, 1.0);
}
