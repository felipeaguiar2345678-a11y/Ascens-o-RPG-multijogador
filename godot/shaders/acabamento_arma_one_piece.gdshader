shader_type canvas_item;

uniform vec4 cor_assinatura : source_color = vec4(0.8, 0.85, 0.95, 1.0);
uniform float intensidade : hint_range(0.0, 1.0) = 0.4;
uniform bool raridade_especial = false;

void fragment() {
	vec4 base = texture(TEXTURE, UV) * COLOR;
	float mascara = base.a;
	float faixa = smoothstep(0.015, 0.12, 1.0 - abs(UV.x - (0.30 + UV.y * 0.30)));
	float brilho_lamina = faixa * smoothstep(0.18, 0.36, UV.y) * (1.0 - smoothstep(0.78, 0.96, UV.y));
	float reflexo = pow(max(0.0, 1.0 - abs(UV.x - (0.40 + UV.y * 0.20)) * 18.0), 7.0);
	float forca = intensidade * (raridade_especial ? 0.48 : 0.24);
	vec3 cor = mix(base.rgb, cor_assinatura.rgb, brilho_lamina * forca);
	cor += cor_assinatura.rgb * reflexo * forca * 0.38;
	COLOR = vec4(cor, mascara);
}
