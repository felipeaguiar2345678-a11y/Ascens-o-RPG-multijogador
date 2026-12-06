shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform float intensidade_ondas : hint_range(0.0, 0.08) = 0.018;
uniform float velocidade_ondas : hint_range(0.1, 3.0) = 0.72;
uniform float escala_ondas : hint_range(0.1, 2.0) = 0.58;

varying vec3 posicao_local;

void vertex() {
	posicao_local = VERTEX;
	float onda_a = sin((VERTEX.x + VERTEX.z * 0.38) * escala_ondas + TIME * velocidade_ondas);
	float onda_b = cos((VERTEX.z - VERTEX.x * 0.27) * escala_ondas * 0.73 - TIME * velocidade_ondas * 0.63);
	VERTEX.y += (onda_a * 0.62 + onda_b * 0.38) * intensidade_ondas;
}

void fragment() {
	float ondulacao = sin((posicao_local.x + posicao_local.z) * 0.42 + TIME * 0.9) * 0.035;
	ALBEDO = COLOR.rgb * (1.0 + ondulacao);
	ROUGHNESS = 0.24;
	METALLIC = 0.025;
	SPECULAR = 0.48;
}
