shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

// Água rasa de floresta: correntes alongadas e reflexos suaves,
// com movimento contínuo ao longo do eixo UV do riacho.
void fragment() {
	vec2 uv = UV;
	float corrente = uv.y * 4.8 - TIME * 0.72;
	float ondulacao = sin(corrente * 5.2 + sin(uv.x * 8.0 + TIME * 0.24) * 0.68);
	float ondulacao_fina = sin(corrente * 9.4 - uv.x * 10.0 + TIME * 0.38);
	float brilho_largo = smoothstep(0.68, 0.96, 0.5 + 0.5 * ondulacao);
	float brilho_fino = smoothstep(0.82, 0.99, 0.5 + 0.5 * ondulacao_fina);
	float brilho = brilho_largo * 0.16 + brilho_fino * 0.055;

	vec3 agua_profunda = vec3(0.105, 0.275, 0.295);
	vec3 agua_rasa = vec3(0.19, 0.405, 0.405);
	vec3 agua = mix(agua_profunda, agua_rasa, 0.25 + brilho);
	agua += vec3(0.075, 0.105, 0.085) * brilho;

	ALBEDO = agua;
	ROUGHNESS = 0.24 - brilho * 0.06;
	SPECULAR = 0.62;
}