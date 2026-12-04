shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Água rasa com reflexos quebrados e fluxo discreto.
// Evita faixas transversais repetidas: a superfície deve parecer água,
// não uma textura de piso ou uma sequência de degraus.
void fragment() {
	vec2 uv = UV;
	float fluxo = uv.y * 1.7 - TIME * 0.22;
	float deriva = sin(uv.x * 5.1 + fluxo * 2.4) * 0.035;
	vec2 campo = vec2(uv.x * 3.2 + deriva, fluxo * 2.8);
	float ruido_largo = sin(campo.x * 2.1 + sin(campo.y * 1.4) * 0.8)
		* cos(campo.y * 1.7 - campo.x * 0.55);
	float ruido_fino = sin(campo.x * 7.0 + campo.y * 3.2 + sin(campo.y * 2.0));
	float mascara = smoothstep(0.30, 0.88, ruido_largo * 0.5 + 0.5);
	float reflexo = mascara * (0.035 + max(ruido_fino, 0.0) * 0.035);

	vec3 agua_profunda = vec3(0.075, 0.205, 0.225);
	vec3 agua_rasa = vec3(0.145, 0.335, 0.335);
	vec3 agua = mix(agua_profunda, agua_rasa, 0.36 + ruido_largo * 0.08);
	agua += vec3(0.10, 0.14, 0.12) * reflexo;

	ALBEDO = agua;
	ROUGHNESS = 0.34 - reflexo * 0.8;
	SPECULAR = 0.38;
}
