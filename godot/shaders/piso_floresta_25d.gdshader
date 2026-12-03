shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Variação procedural de baixa frequência para quebrar o aspecto liso do terreno
// sem reintroduzir granulação ou repetição de uma textura de imagem.
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0;
	float macro = noise2d(p * 2.8 + vec2(13.0, 7.0));
	float manchas = noise2d(p * 11.0 + vec2(37.0, 19.0));
	float detalhe = noise2d(p * 34.0 + vec2(71.0, 43.0));

	float variacao = (macro - 0.5) * 0.16;
	variacao += (manchas - 0.5) * 0.075;
	variacao += (detalhe - 0.5) * 0.026;

	vec3 solo = COLOR.rgb * (1.0 + variacao);
	float musgo = smoothstep(0.66, 0.88, manchas) * 0.08;
	solo = mix(solo, solo * vec3(0.82, 0.94, 0.78), musgo);

	ALBEDO = solo;
	ROUGHNESS = 1.0;
}
