class_name Cordao
extends Node3D
## Quebra-cabeça escondido: bandeirinhas num varal e um estandarte com a ordem certa das cores do folguedo.
## Cada golpe na bandeirinha troca a cor dela; quando o varal fica igual ao estandarte, cai uma medalha.

signal resolvido

const CORES := [Color(1.0, 0.13, 0.2), Color(0.08, 0.38, 1.0), Color(0.97, 0.78, 0.12), Color(0.11, 0.6, 0.3)]
const ESPACO := 1.0

var alvo: Array = []  # índices de CORES, da esquerda pra direita
var atual: Array = []
var feito := false
var _bandeiras: Array[Node3D] = []


## Uma bandeirinha que leva golpe (o golpe do Chapéu procura o grupo "alvo").
class Bandeira extends Node3D:
	signal batida
	var vivo := true
	func levar_golpe(_dano: int, _dir: int) -> void:
		batida.emit()


var _sim_bandeira: Array = []  # acessibilidade: símbolo por cor, pra quem não distingue as cores
var _sim_alvo: Array = []


func _simbolo() -> Label3D:
	var l := Label3D.new()
	l.font_size = 48
	l.pixel_size = 0.005
	l.outline_size = 12
	l.modulate = Color.WHITE
	l.outline_modulate = Color(0.05, 0.05, 0.08)
	return l


func _ready() -> void:
	var n := alvo.size()
	for i in n:
		var x := i * ESPACO
		var mastro := Modelos.caixa(Vector3(0.07, 1.3, 0.07), Color(0.45, 0.28, 0.15))
		mastro.position = Vector3(x, 0.65, 0)
		add_child(mastro)
		var b := Bandeira.new()
		b.position = Vector3(x + 0.25, 1.05, 0.05)
		b.add_to_group("alvo")
		b.add_child(Modelos.caixa(Vector3(0.45, 0.35, 0.03), Color.WHITE))
		b.batida.connect(_bateu.bind(i))
		var sim := _simbolo()
		sim.position.z = 0.03
		b.add_child(sim)
		_sim_bandeira.append(sim)
		add_child(b)
		_bandeiras.append(b)
		atual.append((alvo[i] + 1 + i % 2) % CORES.size())  # começa sempre errado
		_pintar(i)
	# estandarte com a ordem certa, por cima do varal
	var meio := (n - 1) * ESPACO / 2.0
	var tabua := Modelos.caixa(Vector3(n * 0.42 + 0.4, 0.75, 0.05), Color(0.96, 0.9, 0.75))
	tabua.position = Vector3(meio + 0.25, 2.55, -0.1)
	add_child(tabua)
	for i in n:
		var q := Modelos.caixa(Vector3(0.3, 0.3, 0.06), CORES[alvo[i]])
		q.position = Vector3(meio + 0.25 + (i - (n - 1) / 2.0) * 0.42, 2.55, -0.05)
		add_child(q)
		var sim := _simbolo()
		sim.text = Acess.SIMBOLOS[alvo[i]]
		sim.position = q.position + Vector3(0, 0, 0.05)
		add_child(sim)
		_sim_alvo.append(sim)
	var placa := Label3D.new()
	placa.text = Tema.TEXTOS.cordao_placa
	placa.font_size = 40
	placa.pixel_size = 0.005
	placa.outline_size = 10
	placa.modulate = Tema.CONTORNO
	placa.position = Vector3(meio + 0.25, 3.2, 0)
	add_child(placa)


func _pintar(i: int) -> void:
	var m := (_bandeiras[i].get_child(0) as MeshInstance3D)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = CORES[atual[i]]
	_sim_bandeira[i].text = Acess.SIMBOLOS[atual[i]]
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat


func _bateu(i: int) -> void:
	if feito:
		return
	atual[i] = (atual[i] + 1) % CORES.size()
	_pintar(i)
	Musica.sfx("clique", 0.1)
	var b := _bandeiras[i]
	b.create_tween().tween_property(b, "rotation:y", TAU, 0.3).from(0.0)
	if atual == alvo:
		feito = true
		Musica.sfx("checkpoint", 0.0)
		for k in _bandeiras.size():  # o varal todo dança
			var tw := _bandeiras[k].create_tween().set_loops(3)
			tw.tween_property(_bandeiras[k], "position:y", 1.35, 0.15).set_delay(k * 0.05)
			tw.tween_property(_bandeiras[k], "position:y", 1.05, 0.15)
		resolvido.emit()


func _process(_delta: float) -> void:
	for l in _sim_bandeira + _sim_alvo:
		l.visible = Acess.simbolos
	for b in _bandeiras:  # o vento balança
		b.rotation.z = sin(Time.get_ticks_msec() / 400.0 + b.position.x) * 0.08
