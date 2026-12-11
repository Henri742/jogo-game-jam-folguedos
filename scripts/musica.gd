extends Node
## Autoload "Musica": trilha em camadas sincronizadas + efeitos sonoros.
## Os WAV vêm de tools/gen_audio.gd.

enum Estado { NADA, INTRO, EXPLORAR, LUTA, MORTE, VITORIA, CHEFE }

signal tocou(nome: String)  # todo som e troca de música: o HUD mostra a legenda (Acess.legendas)

const CAMADAS := ["base", "ritmo", "melodia", "luta_ritmo", "luta_baixo"]
const MIX := {
	Estado.INTRO: [0.0, -80.0, -2.0, -80.0, -80.0],
	Estado.EXPLORAR: [0.0, 0.0, 0.0, -80.0, -80.0],
	Estado.LUTA: [0.0, -80.0, -5.0, 0.0, 0.0],
}

var estado: int = Estado.NADA
var sync := AudioStreamSynchronized.new()
var musica := AudioStreamPlayer.new()
var jingle := AudioStreamPlayer.new()
var faixa := AudioStreamPlayer.new()  # música avulsa (desafio, batuque, festa do final) por cima de tudo
var _antes_faixa := -1
var chefe := AudioStreamPlayer.new()  # trilha tensa da luta com o Boi (toca sozinha, por cima de tudo)
var _mundo := 0
const SUFIXOS := ["", "_sertao", "_rio"]  # camadas que mudam por mapa: base, melodia e baixo da luta
var volumes: Array[float] = []
var _efeitos: Array[AudioStreamPlayer] = []
var _cache := {}
var _tween: Tween
var vol_musica := 0.55   # 0..1, ajustável no menu de pausa
var vol_efeitos := 0.75


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	sync.stream_count = CAMADAS.size()
	for i in CAMADAS.size():
		sync.set_sync_stream(i, _carregar("musica_" + CAMADAS[i], true))
		sync.set_sync_stream_volume(i, -80.0)
		volumes.append(-80.0)
	musica.stream = sync
	add_child(musica)
	add_child(jingle)
	chefe.stream = _carregar("musica_chefe", true)
	add_child(chefe)
	add_child(faixa)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_efeitos.append(p)
	definir_volumes(vol_musica, vol_efeitos)


func definir_volumes(m: float, e: float) -> void:
	vol_musica = m
	vol_efeitos = e
	musica.volume_db = linear_to_db(maxf(m, 0.0001)) - 14.0
	jingle.volume_db = musica.volume_db + 2.0
	chefe.volume_db = musica.volume_db
	faixa.volume_db = musica.volume_db
	for p in _efeitos:
		p.volume_db = linear_to_db(maxf(e, 0.0001)) - 10.0


func _carregar(nome: String, loop := false) -> AudioStream:
	if _cache.has(nome):
		return _cache[nome]
	var caminho := "res://audio/%s.wav" % nome
	if not ResourceLoader.exists(caminho):
		push_warning("Som faltando: " + caminho + " (rode tools/gen_audio.gd)")
		return null
	var s: AudioStreamWAV = load(caminho)
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(round(s.get_length() * s.mix_rate))
	_cache[nome] = s
	return s


func tocar(novo: int) -> void:
	if novo == estado:
		return
	estado = novo
	tocou.emit("musica_%s" % Estado.keys()[novo].to_lower())
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel()
	if novo == Estado.CHEFE:
		for i in volumes.size():
			_tween.tween_method(_volume.bind(i), volumes[i], -80.0, 0.4)
		chefe.play()
		return
	chefe.stop()
	if novo == Estado.MORTE or novo == Estado.VITORIA:
		for i in volumes.size():
			_tween.tween_method(_volume.bind(i), volumes[i], -80.0, 0.25)
		jingle.stream = _carregar("jingle_morte" if novo == Estado.MORTE else "jingle_vitoria")
		jingle.play()
		return
	if not musica.playing:
		musica.play()
	var alvo: Array = MIX[novo]
	# luta entra rápido, o resto volta devagar; as camadas seguem no mesmo compasso
	var tempo := 0.5 if novo == Estado.LUTA else 1.5
	for i in alvo.size():
		_tween.tween_method(_volume.bind(i), volumes[i], float(alvo[i]), tempo)


## Troca a trilha do jogo por uma faixa avulsa (audio/<nome>.wav em loop). sem_faixa() devolve a de antes.
func tocar_faixa(nome: String) -> void:
	if faixa.playing and faixa.stream == _carregar(nome, true):
		return
	if _antes_faixa < 0:
		_antes_faixa = estado
	estado = Estado.NADA  # (NADA não tem mistura: só cala as camadas)
	if _tween:
		_tween.kill()
	jingle.stop()
	for i in volumes.size():
		_volume(-80.0, i)
	chefe.stop()
	faixa.stream = _carregar(nome, true)
	faixa.play()
	tocou.emit(nome)


func sem_faixa(restaurar := true) -> void:
	faixa.stop()
	if not restaurar:
		_antes_faixa = -1
	if _antes_faixa >= 0:
		var volta := _antes_faixa
		_antes_faixa = -1
		estado = Estado.NADA
		tocar(volta)


## Segundos dentro do compasso da faixa avulsa (pra cair no tempo dela).
func tempo_faixa() -> float:
	return faixa.get_playback_position() if faixa.playing else 0.0


## Mapa novo, música nova: troca base, pífano e baixo da luta (a batida é a mesma em todos).
func mundo(i: int) -> void:
	if i == _mundo:
		return
	_mundo = i
	var tocando := musica.playing
	for k in [0, 2, 4]:
		var s := _carregar("musica_" + CAMADAS[k] + SUFIXOS[i], true)
		if s:
			sync.set_sync_stream(k, s)
	if tocando:
		musica.play()


func _volume(db: float, i: int) -> void:
	volumes[i] = db
	sync.set_sync_stream_volume(i, db)


## Som num tom fixo (zabumba grave/aguda); a legenda usa `legenda` em vez do nome do arquivo.
func sfx_tom(nome: String, tom: float, legenda: String) -> void:
	var s := _carregar("sfx_" + nome)
	if s == null:
		return
	tocou.emit(legenda)
	for p in _efeitos:
		if not p.playing:
			p.stream = s
			p.pitch_scale = tom
			p.play()
			return


func sfx(nome: String, variacao := 0.08) -> void:
	var s := _carregar("sfx_" + nome)
	if s == null:
		return
	tocou.emit(nome)
	for p in _efeitos:
		if not p.playing:
			p.stream = s
			p.pitch_scale = 1.0 + randf_range(-variacao, variacao)
			p.play()
			return
