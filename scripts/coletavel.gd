class_name Coletavel
extends Area3D
## Coisa pra pegar no caminho. Quem decide o efeito é o main (sinal `pego`):
##   "estrela"  dinheiro pra lojinha de skins (perde as pegas depois do checkpoint ao morrer)
##   "estrela_tinta" escondida; uma trilha de pegadinhas de tinta na folha entrega onde está; a cada 2,
##              cabe mais tinta na fita. Fica pra sempre, nem a morte tira.
##   "tubo"     tubinho de tinta: enche a fita e volta depois de VOLTA_TUBO segundos
##   "mola"     pulo duplo por Main.MOLA_DURACAO segundos; volta pro lugar depois de VOLTA_MOLA
##   "rascunho" habilidade: lápis de rascunho (libera o Rascunho da fita)

signal pego(c: Coletavel)

const VOLTA_TUBO := 8.0
const VOLTA_MOLA := 14.0  # um pouco depois de a mola acabar (Main.MOLA_DURACAO)

var tipo := "estrela"
var ativo := true
var visual := Node3D.new()
var _t := randf() * TAU
var _rastro: Node3D


static func criar(tipo_: String, p: Vector3) -> Coletavel:
	var c := Coletavel.new()
	c.tipo = tipo_
	c.position = p
	return c


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # só a Borracha
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.45
	cs.shape = sp
	add_child(cs)
	add_child(visual)
	visual.add_child(_modelo())
	body_entered.connect(_entrou)
	if tipo == "estrela_tinta":
		_pista()


func _entrou(b: Node3D) -> void:
	if ativo and b is Borracha:
		pego.emit(self)


func _process(delta: float) -> void:
	_t += delta
	visual.position.y = sin(_t * 3.0) * 0.08
	if tipo == "estrela" or tipo == "tubo":
		visual.rotation.y = _t * 2.2
	elif tipo == "estrela_tinta":
		visual.rotation.y = sin(_t * 1.3) * 0.7  # balança, sem girar
	else:
		visual.rotation.z = sin(_t * 2.0) * 0.15


## Pula, encolhe e some; o tubinho volta sozinho depois.
func pegar() -> void:
	ativo = false
	set_deferred("monitoring", false)
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3.ONE * 1.6, 0.08)
	tw.tween_property(visual, "scale", Vector3.ZERO, 0.14)
	if tipo == "tubo" or tipo == "mola":
		tw.tween_interval(VOLTA_TUBO if tipo == "tubo" else VOLTA_MOLA)
		tw.tween_callback(voltar)
	if _rastro:  # a trilha some junto
		_rastro.create_tween().tween_property(_rastro, "scale", Vector3.ZERO, 1.0)


## Pista na folha: pegadinhas de tinta (bolinhas que vão diminuindo) saindo de perto da estrela
## escondida, e uma estrelinha rabiscada no começo. Quem repara desconfia que tem algo ali.
func _pista() -> void:
	_rastro = Node3D.new()
	_rastro.top_level = true
	add_child(_rastro)
	_rastro.global_position = Vector3(global_position.x, global_position.y, -0.7)
	var mat := Modelos.mat_linha(Color(Tema.TINTA, 0.55))
	var lado := -1.0 if int(global_position.x * 7.0) % 2 == 0 else 1.0  # pra um lado ou pro outro
	for k in 6:
		var d := Vector3(lado * (0.35 + k * 0.42), -0.55 - k * 0.38 + sin(k * 1.7) * 0.12, 0)
		var bola := Modelos.esfera(0.09 - k * 0.008, Tema.TINTA)
		bola.material_override = mat
		bola.scale = Vector3(1.0, 1.0, 0.1)
		bola.position = d
		_rastro.add_child(bola)
	var pts := PackedVector2Array()
	for i in 10:
		var a := PI / 2.0 + TAU * i / 10.0
		pts.append(Vector2(cos(a), sin(a)) * (0.22 if i % 2 == 0 else 0.1))
	var rab := []
	for p in pts:
		rab.append(Vector3(p.x, p.y, 0))
	rab.append(rab[0])
	var im := ImmediateMesh.new()
	Modelos.tiras(im, [rab], 0.035, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = im
	mi.position = Vector3(lado * 2.95, -2.95, 0)
	_rastro.add_child(mi)


func voltar() -> void:
	ativo = true
	set_deferred("monitoring", true)
	visual.scale = Vector3.ONE


func _modelo() -> Node3D:
	var raiz := Node3D.new()
	match tipo:
		"estrela":  # espelhinho do chapéu de Guerreiro
			raiz.add_child(_desenho("espelhinho", 0.0045))
		"estrela_tinta":  # carretel de fitas: cabe mais fita na fita
			raiz.add_child(_desenho("carretel", 0.0042))
		"tubo":  # novelo de fita: enche o chapéu
			raiz.add_child(_desenho("novelo", 0.0042))
		"mola":  # mola de caderno espiral, desenhada a caneta
			var im := ImmediateMesh.new()
			var zig := []
			for i in 9:
				zig.append(Vector3(-0.17 if i % 2 == 0 else 0.17, -0.25 + i * 0.065, 0))
			Modelos.tiras(im, [zig, [Vector3(-0.22, 0.28, 0), Vector3(0.22, 0.28, 0)],
				[Vector3(-0.22, -0.27, 0), Vector3(0.22, -0.27, 0)]], 0.06, Modelos.mat_linha(Tema.VERMELHO))
			var mi := MeshInstance3D.new()
			mi.mesh = im
			raiz.add_child(mi)
		"rascunho":  # fita encantada: carretel dourado
			var d := _desenho("carretel", 0.0042)
			d.modulate = Color(1.0, 0.85, 0.35)
			raiz.add_child(d)
	return raiz


## Desenho chapado de arte/2d (xilogravura), dos dois lados.
func _desenho(arquivo: String, u: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = load("res://arte/2d/%s.svg" % arquivo)
	s.pixel_size = u / 2.0
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s
