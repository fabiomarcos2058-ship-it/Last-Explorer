shader_type spatial;
// Superfície PBR das construções (Poly Haven diff + nor_gl + arm) com quebra de repetição:
//  - uma 2ª amostra do albedo/ARM em escala e rotação diferentes, misturada por uma máscara de ruído
//    em escala grande (as manchas e falhas da textura deixam de formar um padrão em grade);
//  - variação de tom em escala de metros (paredes não ficam com a mesma cor uniforme);
//  - saturação/brilho por material (tetos pintados sem o rosa/laranja da textura original).
// UV já vem em "repetições" (metros / tile) do BuildKit; COLOR traz a sujeira junto ao piso.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 tint : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_tex : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float normal_strength = 1.0;
uniform float saturation = 1.0;
uniform float brightness = 1.0;
uniform float macro_amount = 0.22;
uniform float breakup = 1.0;      // 0 = desliga a 2ª amostra (preset mais leve)
uniform float rough_bias = 0.0;

void fragment() {
	vec2 uv = UV;
	// máscara de mistura: ruído em escala grande (~4 repetições) com transição suave
	float m1 = texture(macro_tex, uv * 0.23).r;
	float m2 = texture(macro_tex, uv * 0.061 + vec2(0.37, 0.11)).g;
	vec4 a = texture(albedo_tex, uv);
	vec3 arm = texture(arm_tex, uv).rgb;
	if (breakup > 0.5) {
		// 2ª amostra: girada ~37° e em escala 0.77 (sem relação inteira com a 1ª => não alinha)
		vec2 uv2 = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8)) * uv * 0.77 + vec2(0.43, 0.19);
		float w = smoothstep(0.42, 0.58, m1);
		a.rgb = mix(a.rgb, texture(albedo_tex, uv2).rgb, w);
		arm = mix(arm, texture(arm_tex, uv2).rgb, w);
	}
	float l = dot(a.rgb, vec3(0.299, 0.587, 0.114));
	vec3 c = mix(vec3(l), a.rgb, saturation) * brightness;
	// variação de tom grande (sujeira/umidade irregular)
	c *= mix(1.0, 0.72 + 0.56 * m2, macro_amount);
	ALBEDO = c * tint.rgb * COLOR.rgb;
	AO = arm.r;
	AO_LIGHT_AFFECT = 0.6;
	ROUGHNESS = clamp(arm.g + rough_bias + (1.0 - m2) * 0.08 * macro_amount, 0.04, 1.0);
	METALLIC = arm.b;
	NORMAL_MAP = texture(normal_tex, uv).rgb;
	NORMAL_MAP_DEPTH = normal_strength;
}
