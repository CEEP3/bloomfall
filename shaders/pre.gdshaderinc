// La couleur du pré, commune au sol et aux brins d'herbe : grandes nappes et petites taches.
vec3 couleur_pre(float grand, float moyen) {
	vec3 frais = vec3(0.120, 0.270, 0.035);
	vec3 tendre = vec3(0.215, 0.390, 0.050);
	vec3 dore = vec3(0.370, 0.410, 0.075);
	vec3 c = mix(frais, tendre, smoothstep(0.30, 0.62, moyen));
	return mix(c, dore, smoothstep(0.50, 0.78, grand) * 0.75);
}
