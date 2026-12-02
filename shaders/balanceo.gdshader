shader_type spatial;
render_mode cull_disabled;
// Algas que se mecen con la corriente. Usa los colores de vértice del modelo.

uniform float amplitud = 0.35;
uniform float velocidad = 1.3;
uniform float rugosidad = 0.8;

vec3 srgb_a_lineal(vec3 c) {
	return mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	float fase = MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.45;
	float h = max(VERTEX.y, 0.0);
	VERTEX.x += sin(TIME * velocidad + fase + VERTEX.y * 1.1) * amplitud * h * 0.18;
	VERTEX.z += cos(TIME * velocidad * 0.8 + fase + VERTEX.y * 0.9) * amplitud * h * 0.1;
}

void fragment() {
	ALBEDO = srgb_a_lineal(COLOR.rgb);
	ROUGHNESS = rugosidad;
}
