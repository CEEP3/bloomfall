// L'eau de l'arrosoir : chaque goutte part du bec et retombe en cloche quelque part dans la zone arrosée.
// INSTANCE_CUSTOM : xy = point de chute dans un disque de rayon 1, z = décalage dans le temps, w = ordre d'apparition.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 bec = vec3(0.44, 0.96, -0.86);
uniform float rayon = 2.2;
uniform float devant = 3.0;             // distance entre Pousse et le centre de la zone
uniform float sol = 0.0;                // hauteur de Pousse au-dessus du sol, sur un véhicule
uniform vec2 penche = vec2(0.0);        // le sol monte : x vers la droite, y vers l'avant
uniform float force = 0.0;              // 0 = fermé, 1 = plein jet
uniform float yeux = 0.0;               // 1 = vu par les yeux de Pousse : gouttes fines et jet plus tendu
uniform vec3 couleur : source_color = vec3(0.62, 0.86, 1.0);
vec3 lieu(float t, vec2 chute) {
	vec3 fin = vec3(chute.x * rayon, 0.0, -devant + chute.y * rayon);
	fin.y = -sol - dot(fin.xz, fin.xz) / 600.0 + fin.x * penche.x - fin.z * penche.y;
	vec3 p = mix(bec, fin, t);
	p.y += (0.5 + 0.16 * (devant + rayon)) * 4.0 * t * (1.0 - t) * 0.55 * (1.0 - 0.6 * yeux);
	return p;
}
void vertex() {
	float t = fract(TIME * 1.5 + INSTANCE_CUSTOM.z);
	vec3 p = lieu(t, INSTANCE_CUSTOM.xy);
	vec3 sens = normalize(lieu(t + 0.03, INSTANCE_CUSTOM.xy) - p + vec3(0.0, 0.0001, 0.0));
	vec3 cote = normalize(cross(sens, vec3(0.31, 0.2, 0.93)));
	vec3 autre = cross(sens, cote);
	float g = INSTANCE_CUSTOM.w < force ? mix(0.6, 1.25, t) : 0.0;
	g *= mix(1.0, 0.12 + 0.75 * smoothstep(0.5, 7.0, length(p - bec)), yeux);
	VERTEX = p + (cote * VERTEX.x + sens * VERTEX.y + autre * VERTEX.z) * g;
}
void fragment() { ALBEDO = couleur; }
