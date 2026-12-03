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
	float micro = noise2d(p * 92.0 + vec2(19.0, 83.0));
	float fibras = noise2d(p * vec2(148.0, 104.0) + vec2(53.0, 29.0));

	float variacao = (macro - 0.5) * 0.22;
	variacao += (manchas - 0.5) * 0.12;
	variacao += (detalhe - 0.5) * 0.055;
	variacao += (micro - 0.5) * 0.035;
	variacao += (fibras - 0.5) * 0.018;

	vec3 solo = COLOR.rgb * (1.0 + variacao);
	// Pequenas clareiras de solo mineral e terra escura surgem em manchas
	// quebradas, nunca em faixas contínuas que possam parecer trilhas.
	float manchas_solo = smoothstep(0.70, 0.91, macro * 0.58 + manchas * 0.42);
	float terra_umida = smoothstep(0.72, 0.94, detalhe * 0.62 + micro * 0.38);
	vec3 terra = vec3(0.72, 0.66, 0.49);
	vec3 humus = vec3(0.70, 0.75, 0.58);
	solo = mix(solo, solo * terra, manchas_solo * 0.105);
	solo = mix(solo, solo * humus, terra_umida * 0.075);
	float musgo = smoothstep(0.60, 0.86, manchas) * 0.12;
	solo = mix(solo, solo * vec3(0.76, 0.91, 0.69), musgo);
	float tufos = smoothstep(0.70, 0.90, micro) * (0.035 + manchas * 0.035);
	solo = mix(solo, solo * vec3(0.70, 0.82, 0.62), tufos);
	float relva_clara = smoothstep(0.74, 0.94, fibras) * 0.035;
	solo = mix(solo, solo * vec3(1.08, 1.10, 0.92), relva_clara);

	ALBEDO = solo;
	ROUGHNESS = 1.0;
}
