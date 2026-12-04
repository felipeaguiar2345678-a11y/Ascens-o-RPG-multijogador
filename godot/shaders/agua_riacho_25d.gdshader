shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Água rasa com reflexos quebrados e fluxo discreto.
// Evita faixas transversais repetidas: a superfície deve parecer água,
// não uma textura de piso ou uma sequência de degraus.
void fragment() {
	vec2 uv = UV;
	float fluxo = uv.y * 1.7 - TIME * 0.22;
	// Distorção em duas escalas quebra a direção uniforme do fluxo:
	// os reflexos deslizam em manchas, como água rasa sobre pedras.
	float dobra = sin(uv.x * 3.7 + fluxo * 1.3) * 0.045;
	vec2 campo = vec2(uv.x * 3.2 + dobra, fluxo * 2.8);
	float ruido_largo = sin(campo.x * 2.1 + sin(campo.y * 1.4) * 0.8)
		* cos(campo.y * 1.7 - campo.x * 0.55);
	float ruido_fino = sin(campo.x * 7.0 + campo.y * 3.2 + sin(campo.y * 2.0));
	float detalhe_ondulacao = sin(campo.x * 3.8 - campo.y * 2.6 + ruido_largo * 1.4);
	float mascara = smoothstep(0.30, 0.88, ruido_largo * 0.5 + 0.5);
	float reflexo = mascara * (0.026 + max(ruido_fino, 0.0) * 0.026);
	float brilho_agua = smoothstep(0.58, 0.94, detalhe_ondulacao * 0.5 + 0.5) * 0.018;
	float angulo_visao = 1.0 - max(dot(normalize(NORMAL), normalize(VIEW)), 0.0);
	float fresnel_suave = pow(clamp(angulo_visao, 0.0, 1.0), 3.0) * 0.045;

	vec3 agua_profunda = vec3(0.055, 0.165, 0.185);
	vec3 agua_rasa = vec3(0.145, 0.335, 0.335);
	vec3 agua = mix(agua_profunda, agua_rasa, 0.36 + ruido_largo * 0.08);
	agua += vec3(0.10, 0.14, 0.12) * reflexo;
	agua += vec3(0.30, 0.39, 0.34) * (brilho_agua + fresnel_suave);

	ALBEDO = agua;
	ROUGHNESS = 0.31 - reflexo * 0.55;
	SPECULAR = 0.42;
}
