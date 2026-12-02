shader_type canvas_item;
// Viñeta de color en los bordes de la pantalla (daño = rojo, frío = azul, sed = ámbar)

uniform vec4 color : source_color = vec4(1.0, 0.0, 0.0, 1.0);
uniform float fuerza : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV - 0.5;
	float d = smoothstep(0.25, 0.75, length(uv * vec2(1.0, 1.15)));
	COLOR = vec4(color.rgb, d * fuerza);
}
