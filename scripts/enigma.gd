class_name Enigma
extends Node3D
## Quebra-cabeças escondidos lá no alto (um por mapa); resolvido, cai uma medalha. Tudo se resolve com o bastão.
## - "zabumba" (Lagoa, coco de roda): a zabumba toca um ritmo; o Chapéu repete batendo nos tambores na ordem.
## - "candeeiro" (Sertão, São João): bater num candeeiro vira ele e os vizinhos (aceso ↔ apagado); acender todos.
## - "carranca" (Velho Chico): bater numa carranca gira ela e a da direita 90°; todas olhando pro rio (←).

signal resolvido

const TOMS := [0.75, 1.0, 1.3]  # zabumba grave, média, aguda
const CORES := [Color(0.85, 0.15, 0.18), Color(0.12, 0.42, 0.9), Color(0.97, 0.76, 0.12)]
const RITMO := [0, 2, 1, 2]
const N := {"zabumba": 3, "candeeiro": 4, "carranca": 3}
const INICIO_CARRANCA := [1, 3, 2]  # quartos de volta a partir de "olhando pro rio"

var tipo := "zabumba"
var estado: Array = []  # zabumba: quantas batidas certas; candeeiro: aceso?; carranca: quartos de volta
var feito := false
var _pecas: Array[Node3D] = []
var _fogos: Array[MeshInstance3D] = []
var _t_mostra := 0.5  # zabumba: espera até tocar o ritmo de novo
var _mostrando := false


## Peça que leva golpe (o golpe do Chapéu procura o grupo "alvo").
class Alvo extends Node3D:
	signal batida
	var vivo := true
	func levar_golpe(_dano: int, _dir: int) -> void:
		batida.emit()


func _ready() -> void:
	var n: int = N[tipo]
	for i in n:
		var p := Alvo.new()
		p.position = Vector3(0.4 + i * 1.1, 0.75, 0.05)
		p.add_to_group("alvo")
		p.batida.connect(_bateu.bind(i))
		add_child(p)
		_pecas.append(p)
		match tipo:
			"zabumba":
				var tambor := Modelos.cilindro(0.34 - i * 0.04, 0.34 - i * 0.04, 0.3, CORES[i], 20)
				tambor.rotation.x = PI / 2.0
				p.add_child(tambor)
				var pele := Modelos.cilindro(0.28 - i * 0.04, 0.28 - i * 0.04, 0.02, Color(0.96, 0.9, 0.75), 20)
				pele.rotation.x = PI / 2.0
				pele.position.z = 0.16
				p.add_child(pele)
				var num := _rotulo(str(i + 1), 56)  # número no couro: dá pra seguir sem cor e sem som
				num.position.z = 0.18
				p.add_child(num)
			"candeeiro":
				var corpo := Modelos.caixa(Vector3(0.3, 0.4, 0.2), Color(0.45, 0.3, 0.18))
				p.add_child(corpo)
				var fogo := Modelos.caixa(Vector3(0.16, 0.26, 0.12), Color.WHITE)
				fogo.position.y = 0.34
				p.add_child(fogo)
				_fogos.append(fogo)
				var cabo := Modelos.caixa(Vector3(0.06, 0.75, 0.06), Color(0.3, 0.2, 0.12))
				cabo.position.y = -0.55
				p.add_child(cabo)
				estado.append(i % 2 == 0)  # começa aceso, apagado, aceso, apagado
				_pintar_fogo(i)
			"carranca":
				var poste := Modelos.caixa(Vector3(0.1, 0.55, 0.1), Color(0.3, 0.2, 0.12))  # fora do Alvo: não gira
				poste.position = Vector3(p.position.x, 0.27, -0.05)
				add_child(poste)
				p.add_child(Modelos.caixa(Vector3(0.5, 0.5, 0.3), Color(0.55, 0.32, 0.16)))  # cabeça
				for y in [0.1, -0.1]:  # juba
					var j := Modelos.caixa(Vector3(0.14, 0.14, 0.32), Color(0.2, 0.12, 0.06))
					j.position = Vector3(0.28, y, 0)
					p.add_child(j)
				var olho := Modelos.caixa(Vector3(0.1, 0.1, 0.02), Color.WHITE)
				olho.position = Vector3(-0.12, 0.1, 0.16)
				p.add_child(olho)
				var focinho := Modelos.caixa(Vector3(0.24, 0.16, 0.24), Color(0.85, 0.2, 0.15))  # bocão aberto: é pra onde ela olha
				focinho.position = Vector3(-0.34, -0.06, 0)
				p.add_child(focinho)
				estado.append(INICIO_CARRANCA[i])
				p.rotation.z = -estado[i] * PI / 2.0
	if tipo == "zabumba":
		estado = [0]
	var placa := _rotulo(Tema.TEXTOS["enigma_" + tipo], 72)
	placa.modulate = Tema.CONTORNO
	placa.outline_modulate = Color(1, 0.97, 0.88)
	placa.position = Vector3(0.4 + (n - 1) * 0.55, 2.3, 0)
	add_child(placa)
	if tipo == "carranca":  # o rio fica pra esquerda
		var seta := _rotulo("← RIO", 80)
		seta.position = Vector3(0.4 + (n - 1) * 0.55, 1.75, 0)
		add_child(seta)


func _rotulo(texto: String, tam: int) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tam
	l.pixel_size = 0.005
	l.outline_size = 12
	l.modulate = Color.WHITE
	l.outline_modulate = Color(0.05, 0.05, 0.08)
	return l


func _pintar_fogo(i: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.72, 0.1) if estado[i] else Color(0.25, 0.25, 0.28)
	_fogos[i].material_override = mat
	_fogos[i].scale = Vector3.ONE * (1.0 if estado[i] else 0.6)


## Zabumba: batida com som (tom do tambor) e pulinho do tambor; a legenda diz "zabumba".
func _tocar(i: int) -> void:
	Musica.sfx_tom("pouso", TOMS[i], "zabumba")
	var p := _pecas[i]
	var tw := p.create_tween()
	tw.tween_property(p, "scale", Vector3.ONE * 1.25, 0.08)
	tw.tween_property(p, "scale", Vector3.ONE, 0.15)


func _bateu(i: int) -> void:
	if feito or _mostrando:
		return
	match tipo:
		"zabumba":
			_tocar(i)
			if i == RITMO[estado[0]]:
				estado[0] += 1
				if estado[0] == RITMO.size():
					_pronto()
			else:  # errou o ritmo: a zabumba toca de novo
				estado[0] = 0
				Musica.sfx("poof", 0.0)
				_t_mostra = 0.8
		"candeeiro":
			for k in [i - 1, i, i + 1]:
				if k >= 0 and k < estado.size():
					estado[k] = not estado[k]
					_pintar_fogo(k)
			Musica.sfx("brilho", 0.1)
			if not estado.has(false):
				_pronto()
		"carranca":
			for k in [i, i + 1]:
				if k < estado.size():
					estado[k] = (estado[k] + 1) % 4
					var p := _pecas[k]
					p.create_tween().tween_property(p, "rotation:z", -estado[k] * PI / 2.0, 0.2)
			Musica.sfx("clique", 0.1)
			if estado.all(func(e): return e == 0):
				_pronto()


func _pronto() -> void:
	feito = true
	Musica.sfx("checkpoint", 0.0)
	for k in _pecas.size():  # tudo dança
		var tw := _pecas[k].create_tween().set_loops(3)
		tw.tween_property(_pecas[k], "position:y", 1.05, 0.15).set_delay(k * 0.05)
		tw.tween_property(_pecas[k], "position:y", 0.75, 0.15)
	resolvido.emit()


## Zabumba: quando o Chapéu está perto, toca o ritmo de tempos em tempos (e depois de cada erro).
func _process(delta: float) -> void:
	if tipo != "zabumba" or feito or _mostrando:
		return
	var main := get_parent()
	if main == null or not ("borracha" in main) or main.borracha == null:
		return
	if main.borracha.global_position.distance_to(global_position + Vector3(1.5, 0, 0)) > 4.0:
		return
	_t_mostra -= delta
	if _t_mostra <= 0.0 and estado[0] == 0:
		_mostrar()


func _mostrar() -> void:
	_mostrando = true
	for i in RITMO:
		_tocar(i)
		await get_tree().create_timer(0.55).timeout
	_mostrando = false
	_t_mostra = 4.0
