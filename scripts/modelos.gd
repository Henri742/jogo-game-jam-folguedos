class_name Modelos
## Peças 3D feitas por código (sem arquivos de modelo).


static func mat(cor: Color, rugosidade := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugosidade
	m.metallic = metal
	if cor.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


## Material de traço "desenhado no papel": sem luz, visível dos dois lados.
static func mat_linha(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if cor.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


static func caixa(tam: Vector3, cor: Color, material: Material = null) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	b.material = material if material else mat(cor)
	var mi := MeshInstance3D.new()
	mi.mesh = b
	return mi


## Cubo de cantos arredondados (superelipsoide). p menor = mais quadrado.
static func caixa_redonda(tam: Vector3, cor: Color, material: Material = null, p := 0.3) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radial_segments = 40
	s.rings = 20
	var arr := s.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in vs.size():
		var v := vs[i] * 2.0
		vs[i] = Vector3(signf(v.x) * pow(absf(v.x), p), signf(v.y) * pow(absf(v.y), p), signf(v.z) * pow(absf(v.z), p)) * tam / 2.0
	var novo := []
	novo.resize(Mesh.ARRAY_MAX)
	novo[Mesh.ARRAY_VERTEX] = vs
	novo[Mesh.ARRAY_INDEX] = arr[Mesh.ARRAY_INDEX]
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, novo)
	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = material if material else mat(cor, 0.6)
	return mi


static func esfera(raio: float, cor: Color, rugosidade := 0.4) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	s.radial_segments = 16
	s.rings = 8
	s.material = mat(cor, rugosidade)
	var mi := MeshInstance3D.new()
	mi.mesh = s
	return mi


## Cilindro em pé (eixo Y). Use raio_topo != raio_base para cone.
static func cilindro(raio_topo: float, raio_base: float, altura: float, cor: Color, lados := 16, material: Material = null) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = raio_topo
	c.bottom_radius = raio_base
	c.height = altura
	c.radial_segments = lados
	c.material = material if material else mat(cor)
	var mi := MeshInstance3D.new()
	mi.mesh = c
	return mi


## Extruda um polígono convexo (anti-horário no plano XY) ao longo de Z.
static func prisma(perfil: PackedVector2Array, profundidade: float, cor: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var z := profundidade / 2.0
	var n := perfil.size()
	var tri := Geometry2D.triangulate_polygon(perfil)  # aceita perfil côncavo também
	for k in range(0, tri.size(), 3):
		var p0 := perfil[tri[k]]
		var p1 := perfil[tri[k + 1]]
		var p2 := perfil[tri[k + 2]]
		if (p1 - p0).cross(p2 - p0) < 0.0:  # garante anti-horário
			var tmp := p1
			p1 = p2
			p2 = tmp
		# frente (+z) e trás (-z); o Godot considera horário como frente
		st.add_vertex(Vector3(p0.x, p0.y, z))
		st.add_vertex(Vector3(p2.x, p2.y, z))
		st.add_vertex(Vector3(p1.x, p1.y, z))
		st.add_vertex(Vector3(p0.x, p0.y, -z))
		st.add_vertex(Vector3(p1.x, p1.y, -z))
		st.add_vertex(Vector3(p2.x, p2.y, -z))
	for i in n:
		var a := perfil[i]
		var b := perfil[(i + 1) % n]
		var af := Vector3(a.x, a.y, z)
		var bf := Vector3(b.x, b.y, z)
		var bt := Vector3(b.x, b.y, -z)
		var at := Vector3(a.x, a.y, -z)
		st.add_vertex(af); st.add_vertex(bf); st.add_vertex(bt)
		st.add_vertex(af); st.add_vertex(bt); st.add_vertex(at)
	st.generate_normals()
	st.set_material(mat(cor, 0.85))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	return mi


## Desenha linhas grossas (listas de Vector3) num ImmediateMesh, no plano XY.
const FITA_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 c1 : source_color;
uniform vec4 c2 : source_color;
uniform vec4 c3 : source_color;
uniform float fase = 0.0;
// fita de cetim do chapéu de Guerreiro: listras no comprido, trama fina, brilho ondulado e beirada escura
void fragment() {
	float v = UV.y;
	float u = UV.x;
	float f = floor(v * 5.0);
	vec3 cor = (f == 2.0) ? c3.rgb : ((f == 1.0 || f == 3.0) ? c2.rgb : c1.rgb);
	float trama = 0.9 + 0.1 * step(0.5, fract(u * 28.0 + v * 2.0));
	float brilho = smoothstep(0.55, 1.0, sin(u * 5.0 - v * 2.5 + fase + TIME * 0.8));
	cor = cor * trama + vec3(brilho * 0.22);
	float borda = 1.0 - step(0.06, min(v, 1.0 - v));
	ALBEDO = mix(cor, vec3(0.07), borda);
}
"""
static var _fita_shader: Shader


## Material de fita com 3 cores (a de fora, a do meio e a do centro).
static func mat_fita(cores: Array) -> ShaderMaterial:
	if not _fita_shader:
		_fita_shader = Shader.new()
		_fita_shader.code = FITA_SHADER
	var m := ShaderMaterial.new()
	m.shader = _fita_shader
	m.set_shader_parameter("c1", cores[0])
	m.set_shader_parameter("c2", cores[1])
	m.set_shader_parameter("c3", cores[2])
	m.set_shader_parameter("fase", randf() * 6.0)
	return m


static func tiras(im: ImmediateMesh, linhas: Array, espessura: float, material: Material, z := 0.0) -> void:
	im.clear_surfaces()
	var tem := false
	for pts in linhas:
		if pts.size() >= 2:
			tem = true
	if not tem:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for pts in linhas:
		var u := 0.0  # UV: x = metros ao longo da fita, y = 0..1 de um lado ao outro (pro shader de fita)
		for i in range(pts.size() - 1):
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var d := Vector2(b.x - a.x, b.y - a.y)
			if d.length() < 0.0001:
				continue
			var nn := Vector2(-d.y, d.x).normalized() * espessura * 0.5
			var a1 := Vector3(a.x + nn.x, a.y + nn.y, z)
			var a2 := Vector3(a.x - nn.x, a.y - nn.y, z)
			var b1 := Vector3(b.x + nn.x, b.y + nn.y, z)
			var b2 := Vector3(b.x - nn.x, b.y - nn.y, z)
			# um pouco de sobra nas pontas pra emendas não abrirem
			var e := Vector3(d.x, d.y, 0).normalized() * espessura * 0.4
			a1 -= e; a2 -= e; b1 += e; b2 += e
			var u2 := u + d.length()
			for v in [[a1, Vector2(u, 0)], [b1, Vector2(u2, 0)], [b2, Vector2(u2, 1)], [a1, Vector2(u, 0)], [b2, Vector2(u2, 1)], [a2, Vector2(u, 1)]]:
				im.surface_set_uv(v[1])
				im.surface_add_vertex(v[0])
			u = u2
	im.surface_end()


## Pivô com um membro (cápsula) pendurado pra baixo; gire o pivô em Z para animar.
static func membro(comprimento: float, raio: float, cor: Color) -> Node3D:
	var pivo := Node3D.new()
	var c := CapsuleMesh.new()
	c.radius = raio
	c.height = comprimento + raio * 2.0
	c.material = mat(cor, 0.6)
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.position.y = -comprimento / 2.0
	pivo.add_child(mi)
	return pivo
