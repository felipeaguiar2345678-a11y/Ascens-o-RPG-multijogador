shader_type canvas_item;

uniform vec4 cor_assinatura : source_color = vec4(0.8, 0.85, 0.95, 1.0);
uniform float intensidade : hint_range(0.0, 1.0) = 0.4;
uniform bool raridade_especial = false;
uniform float nivel_raridade : hint_range(0.0, 4.0) = 0.0;

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	float mascara = base.a;
	float nivel = clamp(nivel_raridade, 0.0, 4.0);
	float pulso = 0.5 + 0.5 * sin(TIME * (1.4 + nivel * 0.34));
	float eixo_lamina = 0.30 + UV.y * 0.30;
	float faixa = smoothstep(0.025, 0.13, 1.0 - abs(UV.x - eixo_lamina));
	float brilho_lamina = faixa * smoothstep(0.16, 0.34, UV.y) * (1.0 - smoothstep(0.78, 0.96, UV.y));
	float reflexo_pos = fract(TIME * (0.12 + nivel * 0.055));
	float reflexo = pow(max(0.0, 1.0 - abs(UV.y - reflexo_pos) * 15.0), 9.0);
	float cintilancia = pow(max(0.0, 1.0 - abs(UV.x - (0.22 + UV.y * 0.52 + sin(TIME * 1.8) * 0.025)) * 22.0), 8.0);
	float forca = intensidade * (raridade_especial ? 0.48 : 0.24);
	float aura_raridade = (nivel / 4.0) * (0.12 + pulso * 0.16);
	vec3 cor = mix(base.rgb, cor_assinatura.rgb, brilho_lamina * forca);
	cor += cor_assinatura.rgb * reflexo * forca * (0.20 + nivel * 0.12);
	cor += cor_assinatura.rgb * cintilancia * aura_raridade;
	if (nivel >= 3.0) {
		cor += cor_assinatura.rgb * brilho_lamina * aura_raridade * 0.55;
	}
	COLOR = vec4(cor, mascara);
}
