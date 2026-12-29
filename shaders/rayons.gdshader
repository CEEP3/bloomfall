// La lumière qu'on voit dans l'air : des rais de soleil qui tombent à travers les arbres.
// Chacun est une bande tournée vers la caméra autour de son axe. INSTANCE_CUSTOM : x = largeur, y = longueur, z = décalage, w = force.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
uniform sampler2D profondeur : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 couleur : source_color = vec3(1.0, 0.86, 0.60);
uniform float force = 0.0;
varying flat vec2 genre;
void vertex() {
	vec3 pied = MODEL_MATRIX[3].xyz;
	vec3 axe = normalize(MODEL_MATRIX[1].xyz);
	vec3 p = pied + axe * (UV.y * INSTANCE_CUSTOM.y);
	vec3 cote = normalize(cross(axe, CAMERA_POSITION_WORLD - p));
	p += cote * (UV.x - 0.5) * INSTANCE_CUSTOM.x * mix(1.35, 0.7, UV.y);
	genre = INSTANCE_CUSTOM.zw;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
}
void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float bord = (1.0 - x * x);
	float stries = 0.65 + 0.35 * sin(UV.x * 17.0 + genre.x * 40.0 + TIME * 0.25) * sin(UV.x * 7.0 - TIME * 0.17 + genre.x * 9.0);
	float long_ = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.45, UV.y);
	float z = textureLod(profondeur, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z * 2.0 - 1.0, 1.0);
	float doux = clamp((VERTEX.z - v.z / v.w) * 0.6, 0.0, 1.0);          // pas de trait net là où le rai touche le sol
	ALBEDO = couleur;
	ALPHA = bord * bord * stries * long_ * doux * smoothstep(3.0, 9.0, -VERTEX.z) * genre.y * force * (0.8 + 0.2 * sin(TIME * 0.4 + genre.x * 20.0));
}
