extends SceneTree
## Gera toda a música (em camadas) e os efeitos sonoros em res://audio/.
## Rodar:  godot --headless --path . --script res://tools/gen_audio.gd
## Depois: godot --headless --path . --import

const SR := 22050
const BPM := 112.0  # baião/coco: anda, mas sem pressa
const BEAT := 60.0 / BPM
const COMPASSOS := 8
const SEN := 0
const QUAD := 1
const TRI := 2
const SERRA := 3

# Sol mixolídio (o "sétimo abaixado" do forró/pífano): G, F, C, G (duas voltas, a 2ª termina em D)
const RAIZES := [43, 41, 48, 43, 43, 41, 48, 50]
const ACORDES := [[0, 4, 7], [0, 4, 7], [0, 4, 7], [0, 4, 7], [0, 4, 7], [0, 4, 7], [0, 4, 7], [0, 4, 7]]
# pífano em colcheias (-1 = pausa), escala de Sol com Fá natural
const MELODIA := [
	[79, -1, 79, 81, 83, -1, 81, 79], [77, -1, 77, 79, 81, -1, 79, 77],
	[76, 77, 79, -1, 84, -1, 83, 81], [79, -1, -1, 74, 79, -1, -1, -1],
	[83, -1, 83, 84, 86, -1, 84, 83], [81, -1, 81, 83, 84, -1, 81, 77],
	[76, -1, 79, 76, 72, -1, 76, 79], [78, -1, 81, 79, 78, -1, 74, -1],
]

# tema da tela de título: mais festeiro, sobe e desce no pífano
const MELODIA_TITULO := [
	[79, 81, 83, -1, 83, 81, 79, -1], [77, 79, 81, -1, 79, 77, 74, -1],
	[76, 79, 84, -1, 84, 83, 81, 79], [81, -1, 79, -1, 74, -1, -1, -1],
	[79, 81, 83, 86, -1, 86, 84, 83], [84, -1, 81, -1, 77, 79, 81, -1],
	[83, 81, 79, 76, 79, -1, 76, 74], [79, -1, -1, -1, 74, -1, 79, -1],
]

# Sertão: xaxado em Mi menor (Em, D, C, B), pífano com o Ré sustenido puxando pro Mi
const RAIZES_SERTAO := [40, 38, 36, 35, 40, 38, 36, 35]
const ACORDES_SERTAO := [[0, 3, 7], [0, 4, 7], [0, 4, 7], [0, 4, 7], [0, 3, 7], [0, 4, 7], [0, 4, 7], [0, 4, 7]]
const MELODIA_SERTAO := [
	[76, -1, 79, 81, 83, -1, 81, 79], [78, -1, 81, -1, 86, 84, 83, 81],
	[79, -1, 76, 79, 84, -1, 83, -1], [83, -1, 81, 78, 75, -1, -1, -1],
	[88, -1, 86, 83, 84, -1, 83, 81], [81, -1, 78, 81, 86, -1, 84, 83],
	[84, 83, 81, 79, 76, -1, 79, -1], [78, -1, 75, 78, 76, -1, -1, -1],
]
# Velho Chico: toada de beira de rio em Lá mixolídio (A, G, D, A ... E)
const RAIZES_RIO := [45, 43, 50, 45, 45, 43, 50, 52]
const MELODIA_RIO := [
	[81, -1, 85, 83, 81, -1, 76, -1], [79, -1, 83, 81, 79, -1, 74, -1],
	[78, -1, 81, 86, 85, -1, 83, 81], [81, -1, -1, 76, 81, -1, -1, -1],
	[85, -1, 85, 86, 88, -1, 86, 85], [83, -1, 79, 83, 86, -1, 83, 79],
	[78, 81, 86, -1, 85, 83, 81, 78], [76, -1, 80, 83, 88, -1, -1, -1],
]

var rng := RandomNumberGenerator.new()
var _raizes: Array = RAIZES
var _acordes: Array = ACORDES


func _init() -> void:
	rng.seed = 7
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://audio"))
	var dur := BEAT * 4.0 * COMPASSOS
	_salvar("musica_base", _base(dur), 0.45)
	_salvar("musica_ritmo", _ritmo(dur, false), 0.5)
	_salvar("musica_melodia", _melodia(dur), 0.4)
	_salvar("musica_luta_ritmo", _ritmo(dur, true), 0.5)
	_salvar("musica_luta_baixo", _luta_baixo(dur), 0.42)
	# cada mapa tem a sua: mesma batida (as camadas de luta seguem juntas), outra harmonia e outro pífano
	for m in [["_sertao", RAIZES_SERTAO, ACORDES_SERTAO, MELODIA_SERTAO], ["_rio", RAIZES_RIO, ACORDES, MELODIA_RIO]]:
		_raizes = m[1]
		_acordes = m[2]
		_salvar("musica_base" + m[0], _base(dur), 0.45)
		_salvar("musica_melodia" + m[0], _melodia(dur, m[3]), 0.4)
		_salvar("musica_luta_baixo" + m[0], _luta_baixo(dur), 0.42)
	_raizes = RAIZES
	_acordes = ACORDES
	_salvar("musica_chefe", _chefe(dur), 0.6)
	var titulo := _base(dur)
	var ritmo := _ritmo(dur, false)
	var pife := _melodia(dur, MELODIA_TITULO)
	for i in titulo.size():
		titulo[i] = titulo[i] * 0.8 + ritmo[i] + pife[i] * 1.2
	_salvar("musica_titulo", titulo, 0.55)
	_salvar("jingle_morte", _jingle_morte(), 0.6)
	_salvar("jingle_vitoria", _jingle_vitoria(), 0.6)
	_sfx()
	_faixas_extras(dur)
	print("audio gerado")
	quit()


# toada dos desafios: pífano lento e baixinho, cheio de respiro (pensar sem pressa)
const MELODIA_ENIGMA := [
	[74, -1, -1, 76, 79, -1, -1, -1], [77, -1, -1, 76, 74, -1, -1, -1],
	[72, -1, 74, -1, 76, -1, -1, -1], [74, -1, -1, -1, -1, -1, -1, -1],
	[79, -1, -1, 81, 83, -1, -1, -1], [81, -1, -1, 79, 77, -1, -1, -1],
	[76, -1, 74, -1, 72, -1, -1, -1], [74, -1, -1, -1, -1, -1, -1, -1],
]


## Faixas que tocam sozinhas (não são camadas): desafio, batuque (só a marcação, pro ritmo da zabumba
## cair em cima dela) e a festa do final.
func _faixas_extras(dur: float) -> void:
	# desafio: só baixo da sanfona, triângulo bem leve e a toada
	var enigma := _buf(dur)
	var pife := _melodia(dur, MELODIA_ENIGMA)
	for c in COMPASSOS:
		var t0 := c * BEAT * 4.0
		_nota(enigma, t0, BEAT * 1.8, midi(RAIZES[c] - 12), 0.3, TRI, 2.0)
		_nota(enigma, t0 + 2.0 * BEAT, BEAT * 1.8, midi(RAIZES[c] - 5), 0.22, TRI, 2.0)
		for i in 4:
			_chimbal(enigma, t0 + i * BEAT + BEAT / 2.0, 0.06, true)
	for i in enigma.size():
		enigma[i] += pife[i] * 0.9
	_salvar("musica_enigma", enigma, 0.5)
	# batuque: marcação firme em cada tempo (zabumba no 1 e no 3, bacalhau no 2 e no 4, triângulo)
	var batuque := _buf(dur)
	for c in COMPASSOS:
		var t0 := c * BEAT * 4.0
		for i in 4:
			var t := t0 + i * BEAT
			if i % 2 == 0:
				_bumbo(batuque, t, 0.55)
			else:
				_caixa(batuque, t, 0.35)
			_chimbal(batuque, t + BEAT / 2.0, 0.1, true)
			_chimbal(batuque, t, 0.05)
	_salvar("musica_batuque", batuque, 0.45)
	# festa do final: baião inteiro, sanfona e o pífano do título, com a zabumba de luta (mais animado)
	var festa := _base(dur)
	var r1 := _ritmo(dur, false)
	var r2 := _ritmo(dur, true)
	var p2 := _melodia(dur, MELODIA_TITULO)
	for i in festa.size():
		festa[i] = festa[i] * 0.8 + r1[i] * 0.7 + r2[i] * 0.4 + p2[i] * 1.2
	_salvar("musica_final", festa, 0.55)


# ------------------------------------------------------------ síntese

static func midi(n: float) -> float:
	return 440.0 * pow(2.0, (n - 69.0) / 12.0)


func _buf(segundos: float) -> PackedFloat32Array:
	var b := PackedFloat32Array()
	b.resize(int(segundos * SR))
	return b


## Nota com envelope; f1 > 0 faz deslizar a frequência. Dá a volta no fim (loop sem emenda).
func _nota(b: PackedFloat32Array, t0: float, dur: float, f0: float, vol: float, onda: int, queda := 6.0, f1 := 0.0, duty := 0.5, vibrato := 0.0) -> void:
	var i0 := int(t0 * SR)
	var n := int(dur * SR)
	var fase := 0.0
	for k in n:
		var t := float(k) / SR
		var f := f0 if f1 <= 0.0 else f0 * pow(f1 / f0, t / dur)
		if vibrato > 0.0:
			f *= 1.0 + 0.012 * sin(TAU * vibrato * t)
		fase += f / SR
		var x := fase - floorf(fase)
		var s := 0.0
		if onda == SEN:
			s = sin(TAU * x)
		elif onda == QUAD:
			s = 1.0 if x < duty else -1.0
		elif onda == TRI:
			s = 4.0 * absf(x - 0.5) - 1.0
		else:
			s = 2.0 * x - 1.0
		var env := minf(1.0, t / 0.004) * exp(-queda * t) * clampf((dur - t) / 0.01, 0.0, 1.0)
		b[(i0 + k) % b.size()] += s * env * vol


## Ruído filtrado: corte baixo = abafado, passa_alta = chiado.
func _ruido(b: PackedFloat32Array, t0: float, dur: float, vol: float, queda: float, corte: float, passa_alta := false, tremolo := 0.0) -> void:
	var i0 := int(t0 * SR)
	var n := int(dur * SR)
	var lp := 0.0
	var a := clampf(corte / SR * TAU, 0.0, 1.0)
	for k in n:
		var t := float(k) / SR
		var r := rng.randf_range(-1.0, 1.0)
		lp += (r - lp) * a
		var s := (r - lp) if passa_alta else lp * 2.0
		var env := minf(1.0, t / 0.002) * exp(-queda * t) * clampf((dur - t) / 0.01, 0.0, 1.0)
		if tremolo > 0.0:
			env *= 0.5 + 0.5 * sin(TAU * tremolo * t)
		b[(i0 + k) % b.size()] += s * env * vol


func _bumbo(b: PackedFloat32Array, t0: float, vol := 0.9) -> void:  # pancada grave da zabumba
	_nota(b, t0, 0.3, 120.0, vol, SEN, 10.0, 55.0)
	_ruido(b, t0, 0.04, vol * 0.3, 40.0, 900.0)


func _caixa(b: PackedFloat32Array, t0: float, vol := 0.5) -> void:  # bacalhau: a vareta no couro de baixo
	_ruido(b, t0, 0.07, vol, 45.0, 5000.0, true)
	_nota(b, t0, 0.05, 420.0, vol * 0.4, TRI, 40.0)


func _chimbal(b: PackedFloat32Array, t0: float, vol := 0.18, aberto := false) -> void:  # triângulo
	for f in [4200.0, 5600.0, 7300.0]:
		_nota(b, t0, 0.5 if aberto else 0.06, f, vol * 0.25, SEN, 5.0 if aberto else 50.0)


func _ganza(b: PackedFloat32Array, t0: float, vol := 0.08) -> void:
	_ruido(b, t0, 0.07, vol, 35.0, 8000.0, true)


func _palma(b: PackedFloat32Array, t0: float, vol := 0.3) -> void:  # palma do coco de roda
	for i in 3:
		_ruido(b, t0 + i * 0.008, 0.06, vol, 40.0, 2500.0, true)


func _eco(b: PackedFloat32Array, atraso: float, ganho: float) -> void:
	var d := int(atraso * SR)
	var copia := b.duplicate()
	for i in b.size():
		b[(i + d) % b.size()] += copia[i] * ganho


# ------------------------------------------------------------ camadas

## Luta com o Boi: Mi frígio, zabumba dobrada, baixo martelando em semicolcheia e o pífano gritando.
func _chefe(dur: float) -> PackedFloat32Array:
	var b := _ritmo(dur, true)
	var raizes := [40, 40, 41, 40, 40, 43, 41, 39]
	for c in COMPASSOS:
		var t0 := c * BEAT * 4.0
		_nota(b, t0, BEAT * 4.0, midi(raizes[c] - 12), 0.18, SERRA, 0.4)  # bordão grave
		for i in 16:
			var n: int = raizes[c] + (1 if i % 8 == 6 else 0)
			_nota(b, t0 + i * BEAT / 4.0, BEAT / 4.0, midi(n), 0.16 if i % 4 == 0 else 0.1, SERRA, 14.0)
		for i in [0, 3, 6]:  # acorde de trítono, em síncope
			for nota in [0, 6, 10]:
				_nota(b, t0 + i * BEAT / 2.0, BEAT / 3.0, midi(raizes[c] + 24 + nota), 0.05, QUAD, 8.0, 0.0, 0.3)
		if c % 2 == 1:  # grito do pífano: sobe em cromático e cai
			for i in 4:
				_nota(b, t0 + 2.0 * BEAT + i * BEAT / 4.0, BEAT / 4.0, midi(83 + i), 0.12, TRI, 3.0, 0.0, 0.5, 7.0)
			_nota(b, t0 + 3.0 * BEAT, BEAT, midi(88), 0.13, TRI, 2.0, midi(76), 0.5, 7.0)
	return b


## Sanfona (fole de serra macia) e o baixo no passo do baião.
func _base(dur: float) -> PackedFloat32Array:
	var b := _buf(dur)
	var passo := [[0.0, 0], [0.75, 7], [1.0, 12], [2.0, 0], [2.75, 7], [3.0, 10]]  # baião: 1, "e" do 1, 2...
	for c in COMPASSOS:
		var t0 := c * BEAT * 4.0
		for p in passo:
			_nota(b, t0 + p[0] * BEAT, BEAT * 0.7, midi(_raizes[c] - 12 + p[1]), 0.32, TRI, 4.0)
		for i in 4:  # acorde da sanfona no contratempo
			for nota in _acordes[c] + [10]:
				_nota(b, t0 + i * BEAT + BEAT / 2.0, BEAT * 0.45, midi(_raizes[c] + 12 + nota), 0.035, SERRA, 4.0, 0.0, 0.5, 5.0)
	return b


## Zabumba no baião, triângulo, ganzá e palmas de coco. Na luta entra o chocalho e a zabumba dobra.
func _ritmo(dur: float, luta: bool) -> PackedFloat32Array:
	var b := _buf(dur)
	for c in COMPASSOS:
		var t0 := c * BEAT * 4.0
		for meio in 2:
			var tm := t0 + meio * 2.0 * BEAT
			_bumbo(b, tm)
			_bumbo(b, tm + 0.75 * BEAT, 0.6)
			if luta:
				_bumbo(b, tm + BEAT, 0.7)
			_caixa(b, tm + 1.5 * BEAT, 0.45)
			_caixa(b, tm + 0.5 * BEAT, 0.2)
		for s16 in 16:
			var ts := t0 + s16 * BEAT / 4.0
			_chimbal(b, ts, 0.16 if s16 % 4 == 2 else 0.07, s16 % 4 == 2 and not luta)
			if luta:  # chocalho
				_ruido(b, ts, 0.09, 0.09 if s16 % 2 == 0 else 0.05, 25.0, 6000.0, true)
			else:
				_ganza(b, ts, 0.06 if s16 % 2 == 0 else 0.035)
		if not luta:
			_palma(b, t0 + BEAT, 0.22)
			_palma(b, t0 + 3.0 * BEAT, 0.22)
		if luta and c % 4 == 3:  # repique da zabumba
			for i in 4:
				_bumbo(b, t0 + 3.0 * BEAT + i * BEAT / 4.0, 0.5)
	return b


## Pífano: sopro (triângulo + um chiadinho de ar) com vibrato e ornamento antes das notas longas.
func _melodia(dur: float, notas: Array = MELODIA) -> PackedFloat32Array:
	var b := _buf(dur)
	for c in COMPASSOS:
		for i in 8:
			var n: int = notas[c][i]
			if n < 0:
				continue
			var t := c * BEAT * 4.0 + i * BEAT / 2.0
			var longa: bool = i == 7 or notas[c][i + 1] < 0
			var d := BEAT * (0.9 if longa else 0.45)
			if longa:  # apojatura de cima, coisa de pifeiro
				_nota(b, t, 0.04, midi(n + 2), 0.1, TRI, 2.0)
			_nota(b, t, d, midi(n), 0.15, TRI, 1.5, 0.0, 0.5, 5.5)
			_nota(b, t, d, midi(n + 12), 0.025, SEN, 2.0)
			_ruido(b, t, d * 0.6, 0.02, 4.0, 3000.0, true)
	_eco(b, BEAT * 0.75, 0.2)
	return b


## Luta com o Boi: baixo da sanfona marcando forte.
func _luta_baixo(dur: float) -> PackedFloat32Array:
	var b := _buf(dur)
	for c in COMPASSOS:
		var t0 := c * BEAT * 4.0
		for i in 8:
			var oitava := 12 if i % 2 == 1 else 0
			_nota(b, t0 + i * BEAT / 2.0, BEAT / 2.0, midi(_raizes[c] - 12 + oitava), 0.24, SERRA, 9.0)
		for i in 4:
			for nota in _acordes[c] + [10]:
				_nota(b, t0 + i * BEAT + BEAT / 2.0, BEAT / 4.0, midi(_raizes[c] + 12 + nota), 0.045, SERRA, 10.0)
	return b


func _jingle_morte() -> PackedFloat32Array:
	var b := _buf(2.6)
	var notas := [67, 66, 65]
	for i in notas.size():
		_nota(b, i * 0.32, 0.3, midi(notas[i]), 0.25, QUAD, 2.0, 0.0, 0.5, 6.0)
	_nota(b, 0.96, 1.3, midi(64), 0.25, QUAD, 1.5, midi(58), 0.5, 7.0)
	_nota(b, 0.96, 0.5, 90.0, 0.6, SEN, 6.0, 40.0)
	return b


func _jingle_vitoria() -> PackedFloat32Array:
	var b := _buf(3.0)
	var notas := [79, 83, 86, 89, 91]  # pífano subindo em Sol mixolídio
	for i in notas.size():
		_nota(b, i * 0.11, 0.11 if i < 4 else 1.6, midi(notas[i]), 0.2, TRI, 3.0 if i < 4 else 1.2, 0.0, 0.5, 5.5)
	for nota in [55, 59, 62, 65]:
		_nota(b, 0.39, 1.8, midi(nota), 0.1, TRI, 1.0)
	for i in 6:
		_caixa(b, i * 0.065, 0.25)
	_bumbo(b, 0.39)
	return b


# ------------------------------------------------------------ efeitos

func _sfx() -> void:
	var b := _buf(0.16)
	_nota(b, 0, 0.15, 330.0, 0.4, QUAD, 4.0, 760.0, 0.25)
	_salvar("sfx_pulo", b, 0.5)
	b = _buf(0.15)
	_nota(b, 0, 0.14, 140.0, 0.8, SEN, 12.0, 50.0)
	_ruido(b, 0, 0.08, 0.3, 30.0, 800.0)
	_salvar("sfx_pouso", b, 0.55)
	b = _buf(0.08)
	_ruido(b, 0, 0.07, 0.4, 20.0, 2500.0)
	_salvar("sfx_traco", b, 0.3)
	b = _buf(0.32)
	_nota(b, 0, 0.3, 110.0, 0.3, QUAD, 2.0, 0.0, 0.5)
	_ruido(b, 0, 0.3, 0.2, 2.0, 300.0, false, 18.0)
	_salvar("sfx_sem_tinta", b, 0.45)
	b = _buf(0.36)
	_ruido(b, 0, 0.35, 0.6, 4.0, 1200.0, false, 16.0)
	_salvar("sfx_apagar", b, 0.5)
	b = _buf(0.4)
	_ruido(b, 0, 0.35, 0.6, 9.0, 3000.0)
	_nota(b, 0, 0.3, 900.0, 0.3, SEN, 8.0, 200.0)
	_salvar("sfx_poof", b, 0.6)
	b = _buf(0.32)
	for i in 4:
		_nota(b, i * 0.06, 0.12, midi([72, 76, 79, 84][i]), 0.3, TRI, 8.0)
	_salvar("sfx_refil", b, 0.5)
	b = _buf(0.28)
	_nota(b, 0, 0.26, 500.0, 0.35, QUAD, 5.0, 150.0, 0.5)
	_salvar("sfx_dano", b, 0.55)
	b = _buf(0.4)
	_nota(b, 0, 0.12, midi(79), 0.3, TRI, 6.0)
	_nota(b, 0.12, 0.26, midi(84), 0.3, TRI, 5.0)
	_salvar("sfx_checkpoint", b, 0.5)
	b = _buf(0.65)
	_ruido(b, 0, 0.6, 0.6, 4.0, 400.0, false, 6.0)
	_nota(b, 0, 0.6, 180.0, 0.2, SEN, 3.0, 90.0)
	_salvar("sfx_mancha", b, 0.5)
	b = _buf(0.05)
	_nota(b, 0, 0.04, 1800.0, 0.3, QUAD, 40.0)
	_salvar("sfx_clique", b, 0.35)
	b = _buf(0.7)
	for i in 3:
		_nota(b, i * 0.2, 0.15, [600.0, 680.0, 560.0][i], 0.3, QUAD, 6.0, 0.0, 0.3, 9.0)
	_salvar("sfx_risada", b, 0.5)
	# mugidos agora são gravação de verdade (Lucien Mahin, CC BY-SA 4.0, Wikimedia Commons "Boerlaedje vatches.ogg"):
	# não sobrescrever. Os sintéticos antigos ficaram em backups/mugido_sintetico/.
	if not FileAccess.file_exists("res://audio/sfx_mugido.wav"):
		_salvar("sfx_mugido", _mugido(1.3, 125.0), 0.6)
		_salvar("sfx_mugido_curto", _mugido(0.7, 150.0), 0.6)
	b = _buf(0.18)
	_ruido(b, 0, 0.16, 0.5, 8.0, 1800.0, false)
	_nota(b, 0, 0.14, 300.0, 0.15, SEN, 10.0, 120.0)
	_salvar("sfx_golpe", b, 0.4)
	b = _buf(0.2)
	_nota(b, 0, 0.12, 220.0, 0.6, SEN, 20.0, 80.0)
	_ruido(b, 0, 0.1, 0.5, 30.0, 2500.0)
	_salvar("sfx_acerto", b, 0.55)
	# entrando no sonho: harpa subindo + brilho + sopro
	b = _buf(2.6)
	var harpa := [60, 64, 67, 71, 72, 76, 79, 83, 84, 88, 91, 95]
	for i in harpa.size():
		_nota(b, i * 0.09, 1.4, midi(harpa[i]), 0.35, TRI, 2.5)
		_nota(b, i * 0.09 + 0.02, 1.0, midi(harpa[i] + 12), 0.08, SEN, 3.0)
	_nota(b, 0.0, 2.4, midi(84), 0.06, SEN, 0.8, 0.0, 0.5, 6.0)
	_ruido(b, 0.0, 1.6, 0.12, 1.5, 900.0)
	_eco(b, 0.23, 0.35)
	_salvar("sfx_sonho", b, 0.45)
	# lápis quebrando: estalo seco de madeira
	b = _buf(0.35)
	_ruido(b, 0, 0.05, 0.9, 60.0, 6000.0, true)
	_ruido(b, 0.03, 0.25, 0.4, 14.0, 2200.0)
	_nota(b, 0, 0.08, 900.0, 0.4, QUAD, 40.0, 300.0)
	_salvar("sfx_crac", b, 0.6)
	# brilhinho (objeto ganhando vida)
	b = _buf(0.6)
	for i in 3:
		_nota(b, i * 0.07, 0.4, midi([88, 91, 96][i]), 0.3, SEN, 6.0)
	_salvar("sfx_brilho", b, 0.4)
	# a "língua" dos brinquedos (resmungos com vogais): Borracha aguda e animada, Apontador grave e rouco
	for i in 3:
		_salvar("sfx_fala_borracha_%d" % (i + 1), _resmungo(330.0, 0.95, 0.0, 11 + i), 0.45)
		_salvar("sfx_fala_apontador_%d" % (i + 1), _resmungo(125.0, 0.95, 0.12, 23 + i), 0.5)


## Fala inventada: sílabas de uma fonte "serrote" passando por dois formantes (vogais), com a
## entonação subindo e descendo. rouco: ruído misturado na voz.
## Mugido: serra grave que sobe e cai, passando por dois filtros que abrem ("mmm" -> "uuu") e fecham.
func _mugido(dur: float, f0: float) -> PackedFloat32Array:
	var b := _buf(dur + 0.1)
	var fase := 0.0
	var lp := 0.0
	var lp2 := 0.0
	for k in int(dur * SR):
		var t := float(k) / SR
		var x := t / dur
		var f := f0 * (1.0 + 0.3 * sin(PI * minf(1.0, x * 1.5)) - 0.2 * x) * (1.0 + 0.012 * sin(TAU * 5.5 * t))
		fase += f / SR
		var s := 2.0 * (fase - floorf(fase)) - 1.0 + rng.randf_range(-0.08, 0.08)  # um pouco de ar
		var corte := 260.0 + 900.0 * smoothstep(0.04, 0.3, x) * (1.0 - 0.6 * x)
		var a := clampf(corte / SR * TAU, 0.0, 1.0)
		lp += (s - lp) * a
		lp2 += (lp - lp2) * a
		b[k] = lp2 * minf(1.0, t / 0.08) * clampf((dur - t) / 0.25, 0.0, 1.0)
	return b


func _resmungo(f0: float, dur: float, rouco: float, semente: int) -> PackedFloat32Array:
	var r := RandomNumberGenerator.new()
	r.seed = semente
	var vogais := [[800.0, 1200.0], [500.0, 1800.0], [320.0, 2300.0], [520.0, 900.0], [340.0, 800.0]]
	var b := _buf(dur)
	var t := 0.03
	var fase := 0.0
	while t < dur - 0.12:
		var sil := r.randf_range(0.07, 0.15)
		var v: Array = vogais[r.randi() % vogais.size()]
		var p0 := f0 * r.randf_range(0.85, 1.3)
		var p1 := p0 * r.randf_range(0.8, 1.15)
		var y := [[0.0, 0.0], [0.0, 0.0]]
		var i0 := int(t * SR)
		for k in int(sil * SR):
			var u := float(k) / (sil * SR)
			fase += lerpf(p0, p1, u) / SR
			var x := 2.0 * (fase - floorf(fase)) - 1.0 + rouco * r.randf_range(-1.0, 1.0)
			var sai := 0.0
			for j in 2:  # ressonador de 2 polos em cada formante
				var w: float = TAU * v[j] / SR
				var raio := 0.97
				var novo: float = x * (1.0 - raio) + 2.0 * raio * cos(w) * y[j][0] - raio * raio * y[j][1]
				y[j][1] = y[j][0]
				y[j][0] = novo
				sai += novo * (1.0 if j == 0 else 0.6)
			var env := sin(PI * u)  # a sílaba abre e fecha (a boca)
			if i0 + k < b.size():
				b[i0 + k] += sai * env
		t += sil + r.randf_range(0.01, 0.06)
	return b


func _salvar(nome: String, b: PackedFloat32Array, pico: float) -> void:
	var maior := 0.0001
	for v in b:
		maior = maxf(maior, absf(v))
	var bytes := PackedByteArray()
	bytes.resize(b.size() * 2)
	for i in b.size():
		bytes.encode_s16(i * 2, int(clampf(b[i] / maior * pico, -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = SR
	w.stereo = false
	w.data = bytes
	var erro := w.save_to_wav(ProjectSettings.globalize_path("res://audio/%s.wav" % nome))
	if erro != OK:
		push_error("falhou salvar " + nome)
