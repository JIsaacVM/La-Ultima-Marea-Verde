shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// La superficie del mar vista desde abajo: manchas de luz que se mueven

uniform vec3 color : source_color = vec3(0.55, 0.9, 1.0);
uniform float intensidad = 0.9;
uniform float escala = 0.22;

float causticas(vec2 p, float t) {
	float v = 0.0;
	v += sin(p.x * 1.3 + t) + sin(p.y * 1.7 - t * 1.2);
	v += sin((p.x + p.y) * 0.9 + t * 0.7) + sin((p.x - p.y) * 1.1 - t * 0.5);
	v += sin(length(p - vec2(3.0, 1.0)) * 1.6 - t);
	v = v * 0.2 + 0.5;
	return pow(clamp(v, 0.0, 1.0), 3.0);
}

varying vec3 pos_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = pos_mundo.xz * escala * 4.0;
	float c = causticas(p, TIME * 0.8);
	float base = 0.25 + 0.2 * sin(pos_mundo.x * 0.05 + TIME * 0.2);
	ALBEDO = color * (base + c * 1.2) * intensidad * 0.5;
}
