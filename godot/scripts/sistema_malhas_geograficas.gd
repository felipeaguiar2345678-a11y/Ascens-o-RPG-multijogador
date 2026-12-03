extends RefCounted
## Constrói malhas 2D persistentes para o terreno cartográfico.
## As matrizes temporárias são copiadas para ArrayMesh antes de retornar;
## o CanvasItem desenha recursos Mesh retidos em cache, não arrays locais.

static func criar(pontos: PackedVector2Array, cor_base: Color, opacidade: float) -> Dictionary:
	if pontos.size() < 3:
		return {}
	var triangulos := Geometry2D.triangulate_polygon(pontos)
	if triangulos.is_empty() or triangulos.size() % 3 != 0:
		return {}

	var vertices := PackedVector3Array()
	var uvs := PackedVector2Array()
	var cores_base := PackedColorArray()
	var cores_textura := PackedColorArray()
	var alpha_textura := clampf(opacidade, 0.0, 1.0)
	for ponto in pontos:
		vertices.append(Vector3(ponto.x, ponto.y, 0.0))
		uvs.append(ponto / 512.0)
		cores_base.append(cor_base)
		cores_textura.append(Color(1.0, 1.0, 1.0, alpha_textura))

	var indices := PackedInt32Array()
	for indice in range(0, triangulos.size(), 3):
		var a_indice := int(triangulos[indice])
		var b_indice := int(triangulos[indice + 1])
		var c_indice := int(triangulos[indice + 2])
		if a_indice < 0 or b_indice < 0 or c_indice < 0:
			continue
		if a_indice >= pontos.size() or b_indice >= pontos.size() or c_indice >= pontos.size():
			continue
		var a: Vector2 = pontos[a_indice]
		var b: Vector2 = pontos[b_indice]
		var c: Vector2 = pontos[c_indice]
		var area_dobrada := (b - a).cross(c - a)
		if not is_finite(area_dobrada) or absf(area_dobrada) <= 0.05:
			continue
		# ArrayMesh usa ordem horária para a face frontal.
		if area_dobrada < 0.0:
			var temporario := b_indice
			b_indice = c_indice
			c_indice = temporario
		indices.append(a_indice)
		indices.append(b_indice)
		indices.append(c_indice)

	if indices.is_empty():
		return {}

	var arrays_base: Array = []
	arrays_base.resize(Mesh.ARRAY_MAX)
	arrays_base[Mesh.ARRAY_VERTEX] = vertices
	arrays_base[Mesh.ARRAY_COLOR] = cores_base
	arrays_base[Mesh.ARRAY_INDEX] = indices
	var malha_base := ArrayMesh.new()
	malha_base.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_base)

	var arrays_textura: Array = []
	arrays_textura.resize(Mesh.ARRAY_MAX)
	arrays_textura[Mesh.ARRAY_VERTEX] = vertices
	arrays_textura[Mesh.ARRAY_COLOR] = cores_textura
	arrays_textura[Mesh.ARRAY_TEX_UV] = uvs
	arrays_textura[Mesh.ARRAY_INDEX] = indices
	var malha_textura := ArrayMesh.new()
	malha_textura.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays_textura)

	return {"base": malha_base, "textura": malha_textura, "triangulos": indices.size() / 3}
