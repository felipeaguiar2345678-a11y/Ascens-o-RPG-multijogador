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
	// Distorção de domínio em duas escalas: manchas de húmus e relva
	// deixam de parecer círculos ou quadrículas repetidas no terreno.
	vec2 dobra = vec2(
		noise2d(p * 3.7 + vec2(29.0, 11.0)),
		noise2d(p * 3.7 + vec2(67.0, 43.0))
	) - vec2(0.5);
	vec2 campo = p + dobra * 0.34;
	float macro = noise2d(campo * 2.8 + vec2(13.0, 7.0));
	float manchas = noise2d(campo * 8.2 + vec2(37.0, 19.0));
	float detalhe = noise2d(p * 34.0 + vec2(71.0, 43.0));
	float micro = noise2d(p * 92.0 + vec2(19.0, 83.0));
	float fibras = noise2d(p * vec2(148.0, 104.0) + vec2(53.0, 29.0));
	float placas_humus = noise2d(campo * 5.1 + vec2(101.0, 59.0));
	float solo_exposto = noise2d(campo * 6.7 + vec2(17.0, 131.0));

	// Aumenta a leitura das manchas de solo em escala natural sem criar
	// círculos, faixas ou trilhas; os detalhes finos continuam subordinados.
	float variacao = (macro - 0.5) * 0.38;
	variacao += (manchas - 0.5) * 0.21;
	variacao += (detalhe - 0.5) * 0.045;
	variacao += (micro - 0.5) * 0.025;
	variacao += (fibras - 0.5) * 0.014;

	vec3 solo = COLOR.rgb * (1.0 + variacao);
	// Pequenas clareiras de solo mineral e terra escura surgem em manchas
	// quebradas, nunca em faixas contínuas que possam parecer trilhas.
	float manchas_solo = smoothstep(0.62, 0.86, placas_humus * 0.56 + manchas * 0.44);
	float terra_umida = smoothstep(0.70, 0.91, detalhe * 0.52 + micro * 0.28 + solo_exposto * 0.20);
	vec3 terra = vec3(0.72, 0.66, 0.49);
	vec3 humus = vec3(0.70, 0.75, 0.58);
	solo = mix(solo, solo * terra, manchas_solo * 0.14);
	solo = mix(solo, solo * humus, terra_umida * 0.10);
	float musgo = smoothstep(0.58, 0.84, placas_humus) * 0.15;
	solo = mix(solo, solo * vec3(0.76, 0.91, 0.69), musgo);
	float tufos = smoothstep(0.70, 0.90, micro) * (0.035 + manchas * 0.035);
	solo = mix(solo, solo * vec3(0.70, 0.82, 0.62), tufos);
	float relva_clara = smoothstep(0.74, 0.94, fibras) * 0.035;
	solo = mix(solo, solo * vec3(1.08, 1.10, 0.92), relva_clara);

	// Pequenas ilhas de umidade quebram a resposta uniforme da superfície.
	// Elas acompanham a variação de cor do vértice perto do riacho sem criar
	// uma faixa desenhada ou um brilho plástico no restante do prado.
	float umidade_micro = smoothstep(0.56, 0.88, manchas * 0.42 + detalhe * 0.33 + micro * 0.25);
	float grao_mineral = noise2d(campo * 19.0 + vec2(137.0, 61.0));
	float oclusao_macia = smoothstep(0.18, 0.82, placas_humus * 0.58 + grao_mineral * 0.42);
	vec3 solo_umido = solo * vec3(0.82, 0.91, 0.82);
	solo = mix(solo, solo_umido, umidade_micro * 0.075);
	float rugosidade = mix(0.985, 0.91, umidade_micro * 0.42 + manchas_solo * 0.12);

	ALBEDO = solo;
	ROUGHNESS = rugosidade;
	AO = 1.0 - oclusao_macia * 0.075;
}
