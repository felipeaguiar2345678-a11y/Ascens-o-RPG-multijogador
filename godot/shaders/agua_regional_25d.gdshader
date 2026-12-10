shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform float intensidade_ondas : hint_range(0.0, 0.08) = 0.018;
uniform float velocidade_ondas : hint_range(0.1, 3.0) = 0.72;
uniform float escala_ondas : hint_range(0.1, 2.0) = 0.58;

varying vec3 posicao_mundo;

void vertex() {
	// A fase usa a coordenada mundial, não o VERTEX local de cada chunk.
	// Assim, a ondulação atravessa rios e lagos sem reiniciar nas emendas 3x3.
	posicao_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float eixo_a = posicao_mundo.x + posicao_mundo.z * 0.38;
	float eixo_b = posicao_mundo.z - posicao_mundo.x * 0.27;
	float onda_a = sin(eixo_a * escala_ondas + TIME * velocidade_ondas);
	float onda_b = cos(eixo_b * escala_ondas * 0.73 - TIME * velocidade_ondas * 0.63);
	VERTEX.y += (onda_a * 0.62 + onda_b * 0.38) * intensidade_ondas;
}

void fragment() {
	float ondulacao_a = sin((posicao_mundo.x + posicao_mundo.z) * 0.42 + TIME * 0.9);
	float ondulacao_b = cos((posicao_mundo.x - posicao_mundo.z * 0.65) * 0.31 - TIME * 0.58);
	float brilho = pow(max(0.0, sin((posicao_mundo.x + posicao_mundo.z * 0.22) * 0.82 + TIME * 0.48)), 14.0);
	float variacao = 0.96 + ondulacao_a * 0.025 + ondulacao_b * 0.014;
	ALBEDO = COLOR.rgb * variacao + vec3(0.055, 0.095, 0.09) * brilho * 0.10;
	ROUGHNESS = 0.22;
	METALLIC = 0.02;
	SPECULAR = 0.52;
}
