class_name Rosto
extends Node
## Rosto dos personagens do Blender: expressões (sobrancelhas, abertura dos olhos e boca),
## piscar sozinho e olhar pra um lado. As peças são filhas do corpo e vêm com prefixo
## ("b_" na Borracha, "a_" no Apontador): olho_E/D > pupila_E/D, sobrancelha_E/D, boca_*, olhoX_E/D.

## sobrancelha: ângulo (positivo = cara de brava) e altura; abertura do olho; bocas em ordem de preferência
const EXPRESSOES := {
	"normal": [0.24, -0.006, 0.9, ["sorriso", "dentes"]],
	"malvado": [0.5, -0.022, 0.85, ["dentes", "sorriso"]],
	"bravo": [0.46, -0.026, 0.78, ["brava"]],
	"esforco": [0.4, -0.02, 0.5, ["brava"]],
	"feliz": [-0.08, 0.018, 1.0, ["aberta", "risada"]],
	"risada": [0.08, 0.0, 0.4, ["risada", "aberta"]],
	"susto": [-0.26, 0.035, 1.15, ["o"]],
	"concentrado": [0.32, -0.016, 0.75, ["reta", "brava"]],
	"desmaio": [-0.2, 0.02, 1.0, ["o"]],
}

var padrao := "normal"
var expressao := "normal"
var olhar := Vector2.ZERO  ## -1..1; x = pra um canto do olho (positivo = longe da câmera), y = pra cima
var _fala := 0.0  # segundos de boca mexendo
var _fala_troca := 0.0
var _fala_aberta := false
var _ate := 0.0
var _olhos: Array[Node3D] = []
var _pupilas: Array[Node3D] = []
var _sobr: Array[Node3D] = []
var _sobr_y: Array[float] = []
var _olhos_x: Array[Node3D] = []
var _bocas := {}
var _ang := 0.0
var _alt := 0.0
var _abre := 1.0
var _piscar := 1.5
var _fechar := 0.0
var _pup := Vector2.ZERO


static func criar(corpo: Node3D, pre: String, inicial := "normal") -> Rosto:
	var r := Rosto.new()
	r.name = "Rosto"
	r.padrao = inicial
	r.expressao = inicial
	for lado in ["E", "D"]:
		r._olhos.append(corpo.find_child(pre + "olho_" + lado, true, false))
		r._pupilas.append(corpo.find_child(pre + "pupila_" + lado, true, false))
		var s: Node3D = corpo.find_child(pre + "sobrancelha_" + lado, true, false)
		r._sobr.append(s)
		r._sobr_y.append(s.position.y)
		r._olhos_x.append(corpo.find_child(pre + "olhoX_" + lado, true, false))
	for c in corpo.get_children():
		if c.name.begins_with(pre + "boca_"):
			r._bocas[String(c.name).trim_prefix(pre + "boca_")] = c
	var e: Array = EXPRESSOES[inicial]
	r._ang = e[0]
	r._alt = e[1]
	r._abre = e[2]
	corpo.add_child(r)
	r._mostrar()
	return r


## Muda a expressão. Com `segundos` > 0 ela volta sozinha pra expressão padrão depois.
func expressar(nome: String, segundos := 0.0) -> void:
	if not EXPRESSOES.has(nome):
		return
	expressao = nome
	_ate = segundos
	_mostrar()


## Mexe a boca (abre e fecha) por `segundos`, por cima da expressão atual.
func falar(segundos: float) -> void:
	_fala = segundos
	_fala_troca = 0.0


func boca_atual() -> String:
	for k in _bocas:
		if _bocas[k].visible:
			return k
	return ""


func _mostrar() -> void:
	var escolhida := ""
	for b in EXPRESSOES[expressao][3]:
		if _bocas.has(b):
			escolhida = b
			break
	if _fala_aberta:
		for b in ["aberta", "o", "risada"]:
			if _bocas.has(b) and b != escolhida:
				escolhida = b
				break
	for k in _bocas:
		_bocas[k].visible = k == escolhida
	var x := expressao == "desmaio"
	for i in 2:
		_olhos[i].visible = not x
		_olhos_x[i].visible = x


func _process(delta: float) -> void:
	if _ate > 0.0:
		_ate -= delta
		if _ate <= 0.0:
			expressar(padrao)
	var e: Array = EXPRESSOES[expressao]
	var k := minf(1.0, 14.0 * delta)
	_ang = lerpf(_ang, e[0], k)
	_alt = lerpf(_alt, e[1], k)
	_abre = lerpf(_abre, e[2], k)
	if _fala > 0.0 or _fala_aberta:
		_fala -= delta
		_fala_troca -= delta
		if _fala_troca <= 0.0:
			_fala_troca = randf_range(0.07, 0.15)
			_fala_aberta = _fala > 0.0 and not _fala_aberta
			_mostrar()
	_piscar -= delta
	if _piscar <= 0.0:
		_piscar = randf_range(1.8, 4.5)
		_fechar = 0.14
	_fechar -= delta
	var piscada := 1.0
	if _fechar > 0.0:
		piscada = absf(_fechar - 0.07) / 0.07  # fecha e abre
	_pup = _pup.lerp(olhar.limit_length(1.0), k)
	for i in 2:
		var lado := -1.0 if i == 0 else 1.0  # E fica do lado -x: a ponta de dentro é a +x
		_olhos[i].scale.y = maxf(0.06, _abre * piscada)
		_pupilas[i].position = Vector3(_pup.x * 0.026, _pup.y * 0.022, 0.0)
		_sobr[i].rotation.z = _ang * lado
		_sobr[i].position.y = _sobr_y[i] + _alt
