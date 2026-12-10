class_name Loja
extends Node3D
## Lojinha do Rabisco Bigodudo: roupas (skins) da Borracha pagas com estrelinhas.
## Cada roupa fica numa prateleira; parada na frente dela, ↑ compra (ou veste, se já é dela).
## Roupa comprada fica pra sempre (nem a morte tira), como as habilidades.

const ROUPAS := [  # [nome, preço, cores (copa, faixa); [] = a de sempre]
	["Guerreiro", 0, []],
	["Pastoril Azul", 5, [Color(0.11, 0.44, 0.85), Color(0.96, 0.96, 0.92)]],
	["Encarnado", 10, [Color(0.85, 0.1, 0.2), Color(0.96, 0.96, 0.92)]],
	["Reisado", 15, [Color(0.11, 0.6, 0.3), Color(0.97, 0.78, 0.12)]],
	["Ouro", 25, [Color(0.98, 0.76, 0.2), Color(0.85, 0.45, 0.12)]],
]
const ESPACO := 0.65  # entre as prateleiras
const PERTO := 0.33  # quão perto da roupa pra poder comprar

var main
var compradas := {0: true}
var vestida := 0
var _precos: Array[Label3D] = []
var _aviso := Label3D.new()
var _fala := Label3D.new()
var _im := ImmediateMesh.new()
var _mat := Modelos.mat_linha(Tema.GRAFITE)
var _t := 0.0
var _t_desenho := 0.0


func _ready() -> void:
	for ox in [-0.13, 0.13]:  # olhos de rabisco, mas de bom humor
		var olho := Modelos.esfera(0.1, Color.WHITE)
		olho.position = Vector3(ox, 0.62, 0.22)
		olho.scale.z = 0.4
		add_child(olho)
		var p := Modelos.esfera(0.05, Color(0.05, 0.05, 0.08))
		p.position = Vector3(ox + 0.03, 0.6, 0.27)
		p.scale.z = 0.4
		add_child(p)
	for i in ROUPAS.size():
		var x := 0.9 + i * ESPACO
		var pe := Modelos.caixa(Vector3(0.5, 0.3, 0.4), Color(0.66, 0.45, 0.24))
		pe.position = Vector3(x, 0.15, -0.3)
		add_child(pe)
		var d := Personagens.borracha(false)
		d.raiz.scale = Vector3.ONE * 0.55
		d.raiz.position = Vector3(x, 0.12, -0.3)
		add_child(d.raiz)
		Personagens.pintar(d, ROUPAS[i][2])
		var l := _rotulo("", Vector3(x - 0.1, 0.95, 0.2), 48)
		l.pixel_size = 0.004
		_precos.append(l)
	Toon.aplicar(self)
	var mi := MeshInstance3D.new()  # o traço de lápis (sem toon: é linha)
	mi.mesh = _im
	add_child(mi)
	_aviso = _rotulo("", Vector3.ZERO, 46)
	_aviso.modulate = Tema.DOODLE
	_aviso.outline_size = 14
	_fala = _rotulo(Tema.TEXTOS.loja_ola, Vector3(2.0, 1.75, 0.3), 36)
	_fala.visible = false
	var placa := _rotulo(Tema.TEXTOS.loja_nome, Vector3(0.9 + 2.0 * ESPACO, 2.35, -0.2), 60)
	placa.modulate = Tema.DOODLE
	_atualizar()
	_desenhar()


func _rotulo(texto: String, pos: Vector3, tam: int) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tam
	l.pixel_size = 0.005
	l.modulate = Tema.CONTORNO
	l.outline_size = 10
	l.position = pos
	add_child(l)
	return l


func _atualizar() -> void:
	for i in ROUPAS.size():  # preço = número + estrelinha desenhada do lado (_desenhar)
		var l := _precos[i]
		l.text = Tema.TEXTOS.loja_vestindo if i == vestida else ("" if compradas.has(i) else str(ROUPAS[i][1]))
		l.font_size = 30 if i == vestida else 48
		l.position.x = 0.9 + i * ESPACO - (0.0 if i == vestida else 0.1)


## Índice da roupa em que ela está parada na frente (-1 = nenhuma).
func _na_frente() -> int:
	var b: Node3D = main.borracha
	var lx := b.global_position.x - global_position.x
	if absf(b.global_position.y - global_position.y) > 0.6:
		return -1
	for i in ROUPAS.size():
		if absf(lx - (0.9 + i * ESPACO)) < PERTO:
			return i
	return -1


func _process(delta: float) -> void:
	_t += delta
	_t_desenho -= delta
	if _t_desenho <= 0.0:
		_t_desenho = 0.12
		_desenhar()
	var b: Node3D = main.borracha
	var lx := b.global_position.x - global_position.x
	_fala.visible = lx > -2.5 and lx < 0.9 + ROUPAS.size() * ESPACO and absf(b.global_position.y - global_position.y) < 2.0
	var i := _na_frente()
	_aviso.visible = i >= 0
	if i < 0:
		return
	var preco: int = ROUPAS[i][1]
	_aviso.position = Vector3(0.9 + i * ESPACO, 1.35, 0.2)
	if i == vestida:
		_aviso.text = ROUPAS[i][0]
	elif compradas.has(i):
		_aviso.text = Tema.TEXTOS.loja_vestir
	elif main.estrelas >= preco:
		_aviso.text = Tema.TEXTOS.loja_comprar % preco
	else:
		_aviso.text = Tema.TEXTOS.loja_falta % (preco - main.estrelas)
	if Input.is_action_just_pressed("cima") and i != vestida:
		comprar(i)


## Compra (se der) e veste a roupa i. Devolve se vestiu.
func comprar(i: int) -> bool:
	if not compradas.has(i):
		var preco: int = ROUPAS[i][1]
		if main.estrelas < preco:
			Musica.sfx("clique", 0.0)
			_fala.text = Tema.TEXTOS.loja_pobre
			return false
		main.gastar_estrelas(preco)
		compradas[i] = true
		_fala.text = Tema.TEXTOS.loja_obrigado
	vestida = i
	Personagens.pintar(main.borracha.m, ROUPAS[i][2])
	main.borracha.m.rosto.expressar("feliz", 1.0)
	Musica.sfx("checkpoint", 0.0)
	_atualizar()
	return true


## O vendedor: rabisco redondo de lápis com um bigodão, chapéu-coco e uma barraquinha.
func _desenhar() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(_t * 8.0)
	var corpo := []
	for k in 19:
		var a := TAU * k / 18.0
		var r := 0.4 + rng.randf_range(-0.03, 0.03)
		corpo.append(Vector3(cos(a) * r, 0.52 + sin(a) * r * 1.05, 0))
	var mexe := sin(_t * 3.0) * 0.03  # o bigode balança quando ele fala
	var bigode := []  # bigodão: cada lado em 3 traços juntos, com a ponta enrolada pra cima
	for s in [-1.0, 1.0]:
		for g in [-0.035, 0.0, 0.035]:
			var lado := []
			for k in 9:
				var u := k / 8.0
				var grosso: float = g * sin(u * PI) * 1.4
				lado.append(Vector3(s * (0.03 + u * 0.48), 0.46 - sin(u * PI) * 0.1 + u * u * u * 0.24 + grosso + mexe * u, 0))
			bigode.append(lado)
	var chapeu := [Vector3(-0.3, 0.92, 0), Vector3(0.3, 0.92, 0), Vector3(0.2, 0.95, 0), Vector3(0.2, 1.25, 0),
		Vector3(-0.2, 1.25, 0), Vector3(-0.2, 0.95, 0), Vector3(-0.3, 0.92, 0)]
	var pernas := [[Vector3(-0.15, 0.14, 0), Vector3(-0.18, 0.0, 0), Vector3(-0.28, 0.0, 0)],
		[Vector3(0.15, 0.14, 0), Vector3(0.18, 0.0, 0), Vector3(0.28, 0.0, 0)]]
	var braco := [Vector3(0.38, 0.5, 0), Vector3(0.6, 0.62 + mexe, 0), Vector3(0.72, 0.8 + mexe * 2.0, 0)]  # apontando as roupas
	# barraquinha: dois postes e um toldo em zigue-zague por cima das prateleiras
	var x1 := 0.9 + (ROUPAS.size() - 1) * ESPACO + 0.45
	var toldo := []
	var k2 := 0
	var x := 0.45
	while x <= x1 + 0.01:
		toldo.append(Vector3(x, 2.05 - (0.12 if k2 % 2 == 1 else 0.0), 0))
		x += 0.25
		k2 += 1
	var linhas := [corpo] + bigode + [chapeu, braco] + pernas
	for i in ROUPAS.size():
		if not compradas.has(i):
			var c := Vector3(0.9 + i * ESPACO + 0.13, 0.95, 0)
			var estrela := []
			for k in 11:
				var a := PI / 2.0 + TAU * k / 10.0
				estrela.append(c + Vector3(cos(a), sin(a), 0) * (0.1 if k % 2 == 0 else 0.045))
			linhas.append(estrela)
	linhas += [[Vector3(0.45, 0.0, 0), Vector3(0.45, 2.05, 0)], [Vector3(x1, 0.0, 0), Vector3(x1, 2.05, 0)], toldo]
	Modelos.tiras(_im, linhas, 0.05, _mat, 0.21)
