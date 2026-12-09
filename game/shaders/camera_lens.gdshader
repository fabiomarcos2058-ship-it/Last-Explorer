shader_type canvas_item;
// Pós-processamento "câmera de ação" (referência: filmagens de urbex com GoPro):
// distorção de barril leve, aberração cromática nas bordas, vinheta e granulação de sensor.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;  // sem mipmaps: gerar mips da tela custava ~4 ms em iGPU
uniform float distortion = 0.08;
uniform float vignette = 0.5;
uniform float grain = 0.045;
uniform float aberration = 0.0025;
uniform float enabled = 1.0;

float rand(vec2 co) {
	return fract(sin(dot(co, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 c = uv - 0.5;
	float r2 = dot(c, c);
	vec2 duv = 0.5 + c * (1.0 - distortion * enabled * (0.5 - r2));
	float ab = aberration * enabled * r2 * 4.0;
	vec3 col;
	col.r = texture(screen_tex, 0.5 + (duv - 0.5) * (1.0 + ab)).r;
	col.g = texture(screen_tex, duv).g;
	col.b = texture(screen_tex, 0.5 + (duv - 0.5) * (1.0 - ab)).b;
	float v = smoothstep(0.9, 0.25, length(c * vec2(1.0, 0.82)));
	col *= mix(1.0, v, vignette * enabled);
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	float n = rand(uv * 913.1 + fract(TIME * 7.13)) - 0.5;
	col += n * grain * enabled * (1.2 - lum);
	COLOR = vec4(max(col, vec3(0.0)), 1.0);
}
