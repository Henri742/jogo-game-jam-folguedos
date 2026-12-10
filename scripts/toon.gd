class_name Toon
## Visual toon com contorno, igual ao da prévia do Blender (arte/personagens_previa.png):
## sombra em duas faixas com tom arroxeado, brilho duro, luz de borda e contorno escuro
## de espessura constante em pixels (casco invertido com normais suavizadas).
## A luz é uma direção fixa (a do sol da fase), então o personagem fica igual em qualquer cena.

const LUZ := Vector3(-0.35, 0.6, 0.7)  # pra onde fica o sol da fase (main.gd: _ambiente)
const CONTORNO_PX := 2.6  # espessura do contorno numa tela de 1080 linhas

const _TOON := """
shader_type spatial;
render_mode unshaded;
uniform vec4 cor : source_color = vec4(1.0);
uniform sampler2D textura : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool usa_textura = false;
uniform vec3 luz = vec3(-0.35, 0.6, 0.7);
uniform vec3 sombra : source_color = vec3(0.66, 0.62, 0.82);
uniform float maciez = 0.035;
uniform float metal = 0.0;
uniform float brilho = 0.3;
uniform float borda = 0.2;
uniform bool tingir = false;  // roupa da lojinha: troca o vermelho por tinta_a e o azul por tinta_b
uniform vec4 tinta_a : source_color = vec4(1.0);
uniform vec4 tinta_b : source_color = vec4(1.0);

void fragment() {
	vec4 c = cor;
	if (usa_textura) {
		c *= texture(textura, UV);
	}
	float mx = max(c.r, max(c.g, c.b));
	if (tingir && mx - min(c.r, min(c.g, c.b)) > 0.3 * mx) {
		c.rgb = (c.r > c.b ? tinta_a.rgb : tinta_b.rgb) * min(mx / 0.9, 1.2);
	}
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 l = normalize(luz);
	float ndl = dot(n, l);
	float aceso = smoothstep(-maciez, maciez, ndl);
	vec3 tom = mix(sombra * (1.0 - 0.15 * metal), vec3(1.0), aceso);
	tom += vec3(0.14 * metal) * smoothstep(0.55 - maciez, 0.55 + maciez, ndl);  // metal: faixa clara a mais
	float corte = 0.955 - 0.04 * metal;
	float esp = smoothstep(corte, corte + 0.01, dot(n, normalize(l + v))) * brilho * aceso;
	float rim = smoothstep(0.62, 0.66, 1.0 - max(dot(n, v), 0.0)) * borda * aceso;
	ALBEDO = c.rgb * tom + vec3(esp + rim);
	//ALFA
}
"""

const _CONTORNO := """
shader_type spatial;
render_mode unshaded, cull_front;
uniform vec4 cor : source_color = vec4(0.08, 0.08, 0.1, 1.0);
uniform float largura = 2.6;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 nv = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	vec2 d = (PROJECTION_MATRIX * vec4(nv, 0.0)).xy;
	float tam = length(d);
	if (tam > 0.00001) {
		d /= tam;
	}
	d.x *= VIEWPORT_SIZE.y / VIEWPORT_SIZE.x;
	clip.xy += d * largura * 2.0 / 1080.0 * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = cor.rgb;
	//ALFA
}
"""

static var _shaders := {}
static var _mats := {}
static var _contornos := {}
static var _mats_contorno := {}


## Troca os materiais de tudo que estiver em `raiz` pelo toon e põe o contorno em cada malha.
## Pode chamar de novo na mesma árvore: o que já foi convertido fica como está.
static func aplicar(raiz: Node, contorno := true) -> void:
	var lista: Array = [raiz]
	lista.append_array(raiz.find_children("*", "MeshInstance3D", true, false))
	for n in lista:
		var mi := n as MeshInstance3D
		if mi == null or mi.mesh == null or mi.name == "contorno":
			continue
		if mi.material_override:
			mi.material_override = material(mi.material_override)
		else:
			for s in mi.mesh.get_surface_count():
				var o := mi.get_surface_override_material(s)
				mi.set_surface_override_material(s, material(o if o else mi.mesh.surface_get_material(s)))
		var px := _largura(mi.name)
		if contorno and px > 0.0 and not mi.has_node("contorno"):
			var c := MeshInstance3D.new()
			c.name = "contorno"
			c.mesh = malha_contorno(mi.mesh)
			c.material_override = _material_contorno(px, _transparente(mi))
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.add_child(c)


## Espessura do contorno pelo nome da peça: brilhos e riscos de dente sem contorno,
## peças pequenas do rosto com contorno mais fino.
static func _largura(nome: String) -> float:
	if nome.contains("brilho") or nome.ends_with("_linha"):
		return 0.0
	if nome.contains("pupila"):
		return CONTORNO_PX * 0.5
	if nome.contains("olho") or nome.contains("boca") or nome.contains("sobrancelha"):
		return CONTORNO_PX * 0.7
	return CONTORNO_PX


## Versão toon de um material (cor, textura, metal, transparência). Linhas de desenho
## (sem luz) e materiais que já são shader ficam como estão.
static func material(orig: Material) -> Material:
	if not orig is BaseMaterial3D:
		return orig
	var b := orig as BaseMaterial3D
	if b.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
		return orig
	if _mats.has(orig):
		return _mats[orig]
	var m := ShaderMaterial.new()
	var transparente := b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	m.shader = _shader(transparente)
	if transparente:
		m.render_priority = -1  # antes do contorno dela (ver _material_contorno)
	m.set_shader_parameter("cor", b.albedo_color)
	if b.albedo_texture:
		m.set_shader_parameter("textura", b.albedo_texture)
		m.set_shader_parameter("usa_textura", true)
	m.set_shader_parameter("metal", b.metallic)
	m.set_shader_parameter("brilho", lerpf(0.55, 0.08, b.roughness))
	m.set_shader_parameter("luz", LUZ)
	_mats[orig] = m
	return m


static func _shader(transparente: bool) -> Shader:
	if not _shaders.has(transparente):
		var s := Shader.new()
		s.code = _TOON.replace("//ALFA", "ALPHA = c.a;" if transparente else "")
		if transparente:
			s.code = s.code.replace("render_mode unshaded;", "render_mode unshaded, depth_draw_always;")
		_shaders[transparente] = s
	return _shaders[transparente]


## Peça transparente (corpo da caneta): ela grava profundidade e é desenhada antes do próprio
## contorno, que também vai pra fila transparente. Assim o casco escuro só aparece na borda,
## não através do plástico.
static func _material_contorno(px: float, transparente := false) -> ShaderMaterial:
	var chave := Vector2(px, 1.0 if transparente else 0.0)
	if not _mats_contorno.has(chave):
		var nome := "contorno_t" if transparente else "contorno"
		if not _shaders.has(nome):
			var s := Shader.new()
			s.code = _CONTORNO.replace("//ALFA", "ALPHA = 1.0;" if transparente else "")
			_shaders[nome] = s
		var m := ShaderMaterial.new()
		m.shader = _shaders[nome]
		m.set_shader_parameter("largura", px)
		m.set_shader_parameter("cor", Tema.CONTORNO)
		_mats_contorno[chave] = m
	return _mats_contorno[chave]


static func _transparente(mi: MeshInstance3D) -> bool:
	var m := mi.material_override if mi.material_override else mi.get_surface_override_material(0)
	return m is ShaderMaterial and (m as ShaderMaterial).render_priority < 0


## Cópia da malha (todas as superfícies juntas) com as normais somadas por posição:
## nas quinas duras cada vértice aparece repetido com normais diferentes, e o casco abriria
## buracos. Somando, o contorno "infla" sem rachar.
static func malha_contorno(mesh: Mesh) -> ArrayMesh:
	if _contornos.has(mesh):
		return _contornos[mesh]
	var vs := PackedVector3Array()
	var ns := PackedVector3Array()
	var idx := PackedInt32Array()
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var base := vs.size()
		var sv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		vs.append_array(sv)
		ns.append_array(arr[Mesh.ARRAY_NORMAL])
		var si = arr[Mesh.ARRAY_INDEX]
		if si == null or (si as PackedInt32Array).is_empty():
			for i in sv.size():
				idx.append(base + i)
		else:
			for i in si:
				idx.append(base + i)
	var soma := {}
	var chaves: Array[Vector3] = []
	chaves.resize(vs.size())
	for i in vs.size():
		var k := vs[i].snappedf(0.0005)
		chaves[i] = k
		soma[k] = soma.get(k, Vector3.ZERO) + ns[i]
	for i in vs.size():
		ns[i] = (soma[chaves[i]] as Vector3).normalized()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = vs
	a[Mesh.ARRAY_NORMAL] = ns
	a[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_contornos[mesh] = am
	return am
