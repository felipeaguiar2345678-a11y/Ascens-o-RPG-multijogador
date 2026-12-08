shader_type canvas_item;

uniform vec4 cor_assinatura : source_color = vec4(0.8, 0.85, 0.95, 1.0);
uniform float intensidade : hint_range(0.0, 1.0) = 0.4;
uniform bool raridade_especial = false;
uniform float nivel_raridade : hint_range(0.0, 4.0) = 0.0;
uniform float desgaste : hint_range(0.0, 1.0) = 0.0;
uniform float sujeira : hint_range(0.0, 1.0) = 0.0;
uniform int perfil_dano_especial = 0; // 1 Enma, 2 Yoru, 3 Bisento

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
	float aura_raridade = (nivel / 4.0) * (0.12 + pulso * 0.16) * (1.0 - desgaste * 0.78);
	vec3 cor = mix(base.rgb, cor_assinatura.rgb, brilho_lamina * forca);
	cor += cor_assinatura.rgb * reflexo * forca * (0.20 + nivel * 0.12);
	cor += cor_assinatura.rgb * cintilancia * aura_raridade;
		if (nivel >= 3.0) {
			cor += cor_assinatura.rgb * brilho_lamina * aura_raridade * 0.55;
		}
		// Sujeira irregular concentrada nas áreas de contato e na guarda.
		float ruido_sujeira = fract(sin(dot(floor(UV * vec2(37.0, 61.0)), vec2(12.9898, 78.233))) * 43758.5453);
		float mancha = smoothstep(0.54, 0.88, ruido_sujeira) * sujeira * smoothstep(0.18, 0.48, UV.y);
		cor = mix(cor, cor * vec3(0.40, 0.34, 0.27), mancha * 0.52);
		// Riscos finos atravessam a lâmina sem substituir sua silhueta.
		float risco_a = 1.0 - smoothstep(0.0, 0.012 + desgaste * 0.012, abs(UV.x - (0.18 + UV.y * 0.72)));
		float risco_b = 1.0 - smoothstep(0.0, 0.009 + desgaste * 0.012, abs(UV.x - (0.78 - UV.y * 0.48)));
		float riscos = max(risco_a, risco_b) * smoothstep(0.18, 0.62, desgaste) * smoothstep(0.16, 0.34, UV.y);
		cor = mix(cor, vec3(0.18, 0.19, 0.20), riscos * 0.68);
		// Nas peças críticas, pequenas lascas quebram o reflexo metálico.
		float lasca = step(0.94, fract(sin(dot(floor(UV * vec2(23.0, 47.0)), vec2(31.7, 19.3))) * 24634.634));
		float danos_criticos = lasca * step(0.75, desgaste) * smoothstep(0.18, 0.38, UV.y);
		cor = mix(cor, vec3(0.09, 0.08, 0.08), danos_criticos * 0.75);
		// Cada arma lendária conserva uma assinatura de dano própria.
		if (perfil_dano_especial == 1) {
			float veia_enma = 1.0 - smoothstep(0.0, 0.018 + desgaste * 0.012, abs(UV.x - (0.24 + sin(UV.y * 17.0) * 0.07)));
			float energia_enma = veia_enma * smoothstep(0.38, 0.72, desgaste) * (0.35 + pulso * 0.25);
			cor = mix(cor, vec3(0.30, 0.08, 0.48), energia_enma);
		} else if (perfil_dano_especial == 2) {
			float borda_escura = smoothstep(0.12, 0.30, UV.x) * (1.0 - smoothstep(0.70, 0.88, UV.x));
			float oxido_sombrio = borda_escura * desgaste * 0.38;
			cor = mix(cor, vec3(0.055, 0.045, 0.065), oxido_sombrio);
		} else if (perfil_dano_especial == 3) {
			float fissura_a = 1.0 - smoothstep(0.0, 0.014 + desgaste * 0.018, abs(UV.x - (0.38 + UV.y * 0.24)));
			float fissura_b = 1.0 - smoothstep(0.0, 0.012 + desgaste * 0.016, abs(UV.x - (0.62 - UV.y * 0.20)));
			float tremor_quebra = max(fissura_a, fissura_b) * smoothstep(0.30, 0.72, desgaste);
			cor = mix(cor, vec3(0.18, 0.72, 0.88), tremor_quebra * (0.30 + pulso * 0.24));
		}
		COLOR = vec4(cor, mascara);
}
