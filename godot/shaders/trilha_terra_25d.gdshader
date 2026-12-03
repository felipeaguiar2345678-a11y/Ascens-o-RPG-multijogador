shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Terra batida com variação de cor em várias escalas, para evitar
// o aspecto de faixa lisa ou prancha sobre o gramado.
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
	vec2 p = UV * vec2(3.0, 5.2);
	float macro = noise2d(p * 2.0 + vec2(13.0, 7.0));
	float granulo = noise2d(p * vec2(35.0, 48.0) + vec2(31.0, 17.0));
	float cascalho = noise2d(p * vec2(76.0, 96.0) + vec2(61.0, 43.0));

	float variacao = (macro - 0.5) * 0.16;
	variacao += (granulo - 0.5) * 0.12;
	variacao += (cascalho - 0.5) * 0.045;

	vec3 terra = vec3(0.225, 0.165, 0.105) * (1.0 + variacao);
	float poeira = smoothstep(0.78, 0.96, cascalho) * 0.07;
	terra = mix(terra, vec3(0.31, 0.245, 0.17), poeira);

	ALBEDO = terra;
	ROUGHNESS = 1.0;
	SPECULAR = 0.04;
}
