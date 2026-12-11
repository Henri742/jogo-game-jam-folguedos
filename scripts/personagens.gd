class_name Personagens
## Personagens 2D em estilo xilogravura de cordel (desenhos em arte/2d/*.svg), montados como
## bonecos de papel recortado: cada peça é um Sprite3D chapado, e o jogo gira as juntas
## (ombros e quadris) e o pivô do corpo. Vista de lado: frente = +X, pés na origem.
## O braço/perna [1] fica na frente do corpo (perto da câmera), o [0] atrás.
## Pra virar, espelha o visual em X (Personagens.virar).

const CORPO_Y := 0.32
const _A_CORPO := 0.2
## Ombro e quadril: x = meia distância entre os dois (o da frente fica em +x), y = altura,
## z = afastamento de frente/trás do corpo
const _B_OMBRO := Vector3(0.27, 0.58, 0.06)
const _B_QUADRIL := Vector3(0.0, 0.34, 0.04)
const _A_QUADRIL := Vector3(0.0, 0.22, 0.04)
## Metros por unidade dos SVGs (cada SVG tem textura no dobro do viewBox)
const _U_CHAPEU := 0.0033
const _U_BOI := 0.003
const _U_ROSTO := 0.0026
const _U_ARMA := 0.00304
## A mão fechada segura a arma atravessada, como uma espada: ela aponta pra frente do braço (+X).
## LAPIS_PEGA = quanto da arma fica atrás da mão; LAPIS_ESCALA = tamanho dela na mão e nas costas.
const LUVA_FURO := 0.0
const LAPIS_PEGA := 0.16
const LAPIS_ESCALA := 0.8
## Espada guardada nas costas, como na bainha (filha do corpo): cabo pra cima, atrás do chapéu.
const COSTAS_POS := Vector3(-0.3, 0.6, -0.06)
const COSTAS_GIRO := PI - 0.3
## Cores de sempre do Chapéu: copa (fachada da igreja) e faixa (onde fica o rosto)
const COR_COPA := Color(0.91, 0.15, 0.17)
const COR_FAIXA := Color(0.97, 0.78, 0.12)


## O Chapéu de Guerreiro: copa em forma de fachada de igreja, cheia de espelhinhos, rosto na
## faixa, cordão trançado com medalha e fitas na aba. Leva nas costas o bastão de estrela do Mestre.
## Devolve {raiz, corpo, bracos[2], pernas[2], arma, rosto, copa, faixa}.
## com_vida = false: só o chapéu (sem rosto, braços nem pernas), como na vitrine da loja.
static func borracha(com_vida := true) -> Dictionary:
	var d := _base(CORPO_Y)
	var ancora := Vector2(100, 196)
	d.copa = desenho("chapeu_a", _U_CHAPEU, ancora, -0.02)
	d.faixa = desenho("chapeu_b", _U_CHAPEU, ancora, -0.02)
	for s in [desenho("chapeu_aba", _U_CHAPEU, ancora, -0.03), d.copa, d.faixa, desenho("chapeu_linhas", _U_CHAPEU, ancora, 0.0)]:
		d.corpo.add_child(s)
	pintar(d, [])
	var rosto := _rosto(d, Vector2(0.14, 0.17), 1.0, 0.12)
	if com_vida:
		d.rosto = Rosto.criar(rosto, "", "normal")
		_membros(d, "chapeu", _B_OMBRO, _B_QUADRIL, Vector2(20, 6), Vector2(22, 11))
		d.arma = lapis_metade()
		d.corpo.add_child(d.arma)
		nas_costas(d.arma)
	else:
		rosto.visible = false
	return d


## Dois postes de madeira nas pontas de um varal de bandeirolas (desenho com âncora (150, 0); o cordão
## sai de x 0 e 300, y 6 do SVG), do chão até o cordão: o varal não fica solto no ar.
static func postes_bandeirola(pai: Node3D, s: Sprite3D, u: float, chao: float) -> void:
	var topo := s.position.y + 24.0 * u + 0.1  # desenho() desce o sprite 30 u (meio da textura); o cordão está a 6 u da âncora
	for lado in [-1.0, 1.0]:
		var p := Modelos.cilindro(0.06, 0.08, topo - chao, Color(0.5, 0.32, 0.16), 8)
		p.position = Vector3(s.position.x + lado * 150.0 * u, (topo + chao) / 2.0, s.position.z - 0.03)
		pai.add_child(p)


## Roupa (skin) do Chapéu: cores[0] na copa e cores[1] na faixa ([] = cores de sempre).
static func pintar(d: Dictionary, cores: Array) -> void:
	d.copa.modulate = COR_COPA if cores.is_empty() else cores[0]
	d.faixa.modulate = COR_FAIXA if cores.is_empty() else cores[1]


## O Boi do Reisado: lombo vermelho com estrelas, cabeça preta de chifres com fitas e saia azul.
## Não carrega nada: o caos é ele correndo, dando cabeçada e chacoalhando a saia.
## Devolve {raiz, corpo, bracos[] (nenhum), pernas[2], arma = null, rosto}.
static func apontador(com_vida := true) -> Dictionary:
	var d := _base(_A_CORPO)
	d.corpo.add_child(desenho("boi", _U_BOI, Vector2(130, 191), 0.0))
	var rosto := _rosto(d, Vector2(0.36, 0.34), 0.9, 0.2)
	for c in rosto.get_children():  # a boca vai pro meio do focinho, embaixo das ventas (não na beirada)
		if c.name.begins_with("boca_"):
			c.position += Vector3(0.085, 0.01, 0.01)
			c.scale = Vector3.ONE * 0.8
	if com_vida:
		d.rosto = Rosto.criar(rosto, "", "malvado")
		for s in [-1.0, 1.0]:  # pezinhos debaixo da saia
			var p := Node3D.new()
			p.position = Vector3(0.18 * s, _A_QUADRIL.y, -0.03)  # atrás da saia: só o pé aparece embaixo
			p.add_child(desenho("boi_perna", _U_BOI, Vector2(22, 4), 0.0))
			d.raiz.add_child(p)
			d.pernas.append(p)
	else:
		rosto.visible = false
	return d


## Põe a arma no punho fechado (filha do braço, que pende em -Y; `punho` = comprimento
## do braço até o punho): atravessada, apontando pra frente do braço.
static func segurar_lapis(lapis: Node3D, punho: float) -> void:
	lapis.scale = Vector3.ONE * LAPIS_ESCALA
	lapis.rotation = Vector3(0, 0, -PI / 2.0)
	lapis.position = Vector3(-LAPIS_PEGA, -punho - LUVA_FURO, 0.01)


## Guarda a arma nas costas (filha do corpo).
static func nas_costas(lapis: Node3D) -> void:
	lapis.scale = Vector3.ONE * LAPIS_ESCALA
	lapis.rotation = Vector3(0, 0, COSTAS_GIRO)
	lapis.position = COSTAS_POS


## Vira o visual pra um lado (dir = 1 direita, -1 esquerda) espelhando em X, como um boneco de
## papel virando. `mais` não é usado (era quanto girar o rosto pra câmera no modelo 3D).
static func virar(visual: Node3D, dir: float, k: float, _mais := 0.0) -> void:
	visual.scale.x = lerpf(visual.scale.x, signf(dir), k)


## Bastão do Mestre em pé. Origem = cabo; cresce em +Y até a estrela (PONTA_GRAFITE).
static func lapis_metade() -> Node3D:
	var raiz := Node3D.new()
	raiz.add_child(desenho("bastao", _U_ARMA, Vector2(20, 280), 0.0))
	return raiz


## Distância do cabo até a estrela do bastão.
const PONTA_GRAFITE := 0.84


## Peça chapada de um SVG de arte/2d. `ancora` (em unidades do SVG) fica na origem do nó.
static func desenho(arquivo: String, u: float, ancora: Vector2, z: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = load("res://arte/2d/%s.svg" % arquivo)
	s.pixel_size = u / 2.0
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var meio := s.texture.get_size() / 4.0  # textura no dobro do viewBox: metade dela em unidades
	s.position = Vector3((meio.x - ancora.x) * u, (ancora.y - meio.y) * u, z)
	return s


static func _base(altura: float) -> Dictionary:
	var raiz := Node3D.new()
	var corpo := Node3D.new()  # pivô do amassa-e-estica, na base do corpo
	corpo.position.y = altura
	raiz.add_child(corpo)
	return {"raiz": raiz, "corpo": corpo, "bracos": [], "pernas": [], "arma": null, "rosto": null}


## Rosto chapado na frente do corpo: olhos (com pupila), sobrancelhas, olhos em X e as bocas,
## com os nomes que o Rosto procura. `olhos` = meio dos dois olhos; `boca_y` = altura da boca.
static func _rosto(d: Dictionary, olhos: Vector2, escala: float, boca_y: float) -> Node3D:
	var r := Node3D.new()
	r.name = "rosto"
	r.position.z = 0.02
	r.scale = Vector3.ONE * escala
	d.corpo.add_child(r)
	var e := olhos / escala
	for lado in ["E", "D"]:
		var x := e.x + (-0.055 if lado == "E" else 0.055)
		var olho := Node3D.new()
		olho.name = "olho_" + lado
		olho.position = Vector3(x, e.y, 0)
		olho.add_child(desenho("olho", _U_ROSTO, Vector2(16, 20), 0.0))
		var pupila := Node3D.new()  # o Rosto mexe este nó; o desenho fica um pouco pra frente (+X)
		pupila.name = "pupila_" + lado
		pupila.add_child(desenho("pupila", _U_ROSTO, Vector2(7, 12), 0.01))
		olho.add_child(pupila)
		r.add_child(olho)
		var s := desenho("sobrancelha", _U_ROSTO, Vector2(20, 8), 0.015)
		var sobr := Node3D.new()
		sobr.name = "sobrancelha_" + lado
		sobr.position = Vector3(x, e.y + 0.07, 0)
		sobr.add_child(s)
		r.add_child(sobr)
		var xis := Node3D.new()
		xis.name = "olhoX_" + lado
		xis.position = olho.position
		xis.add_child(desenho("olhox", _U_ROSTO, Vector2(16, 16), 0.0))
		r.add_child(xis)
	for b in ["sorriso", "dentes", "brava", "aberta", "risada", "o", "reta"]:
		var boca := desenho("boca_" + b, _U_ROSTO, Vector2(30, 20), 0.0)
		boca.name = "boca_" + b
		boca.position += Vector3(e.x - 0.01, boca_y / escala, 0)
		r.add_child(boca)
	return r


## Braços (ombro no topo do SVG `<pre>_braco`) e pernas (quadril no topo de `<pre>_perna`).
static func _membros(d: Dictionary, pre: String, ombro: Vector3, quadril: Vector3, a_braco: Vector2, a_perna: Vector2) -> void:
	var u := _U_CHAPEU if pre == "chapeu" else _U_BOI
	for s in [-1.0, 1.0]:  # [0] atrás do corpo, [1] na frente
		var b := Node3D.new()
		b.position = Vector3(ombro.x * s, ombro.y, ombro.z * s)
		b.add_child(desenho(pre + "_braco", u, a_braco, 0.0))
		d.raiz.add_child(b)
		d.bracos.append(b)
	for s in [-1.0, 1.0]:
		var p := Node3D.new()
		p.position = Vector3(quadril.x + 0.06 * s, quadril.y, quadril.z * s)
		p.add_child(desenho(pre + "_perna", u, a_perna, 0.0))
		d.raiz.add_child(p)
		d.pernas.append(p)


## Balanço de andar/parado em comum para os dois personagens.
static func animar_pernas(pernas: Array, andando: bool, tempo: float, k: float) -> void:
	for i in pernas.size():
		var lado := 1.0 if i == 0 else -1.0
		var alvo := sin(tempo * 16.0) * 0.7 * lado if andando else 0.0
		pernas[i].rotation.z = lerp(pernas[i].rotation.z, alvo, k)
