// Les petites fleurs du pré : une tige et une corolle peinte (une des cinq de l'image). Elles lisent la vie de leur case.
shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
uniform sampler2D vie : filter_nearest, repeat_disable;
uniform sampler2D image : source_color, filter_linear_mipmap, repeat_disable;
const vec4 CASES[5] = { vec4(0.01, 0.0, 0.45, 0.43), vec4(0.555, 0.015, 0.43, 0.435), vec4(0.34, 0.335, 0.35, 0.355), vec4(0.005, 0.565, 0.43, 0.43), vec4(0.645, 0.585, 0.355, 0.415) };
varying float tige;
varying vec3 debout;
void vertex() {
	float v = texelFetch(vie, ivec2(INSTANCE_CUSTOM.xy + 0.5), 0).r;
	VERTEX *= smoothstep(0.93, 1.0, v);
	float phase = INSTANCE_CUSTOM.z * 6.28;
	float h = VERTEX.y * VERTEX.y;
	VERTEX.x += sin(TIME * 1.8 + phase) * 0.12 * h;
	VERTEX.z += cos(TIME * 1.3 + phase * 1.4) * 0.09 * h;
	tige = COLOR.r;
	vec4 k = CASES[int(INSTANCE_CUSTOM.w + 0.5) % 5];
	UV = k.xy + UV * k.zw;
	debout = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
void fragment() {
	NORMAL = debout;
	if (tige > 0.5) {
		ALBEDO = vec3(0.12, 0.30, 0.05);
	} else {
		vec4 t = texture(image, UV);
		if (t.a < 0.4) { discard; }
		ALBEDO = t.rgb * 1.15;
	}
	ROUGHNESS = 1.0;
}
