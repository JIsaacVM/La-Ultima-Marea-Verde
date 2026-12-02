shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
// Rayos de sol que bajan desde la superficie (como en la referencia)

uniform vec3 color : source_color = vec3(0.75, 0.95, 1.0);
uniform float intensidad = 0.55;
uniform float fase = 0.0;

void fragment() {
	float borde = smoothstep(0.0, 0.45, UV.x) * smoothstep(1.0, 0.55, UV.x);
	float largo = smoothstep(1.0, 0.0, UV.y);           // se desvanece hacia abajo
	float arriba = smoothstep(0.0, 0.08, UV.y);          // y suave arriba
	float latido = 0.65 + 0.35 * sin(TIME * 0.6 + fase);
	ALBEDO = color * borde * largo * arriba * latido * intensidad;
}
