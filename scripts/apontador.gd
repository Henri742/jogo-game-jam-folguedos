class_name Apontador
extends Node3D
## O Boi do Reisado (o nome da classe ficou do jogo antigo). Se soltou da festa e faz um fuá danado:
## corre, dá cabeçada no chão e acorda os bichos, que ficam arengueiros. Não carrega nada.
## No começo passa correndo e derrubando tudo (correr); no meio da fase volta e solta bichos (atacar);
## no fim, manso, vira amigo (main._terminar).

var main
var m: Dictionary
var visual := Node3D.new()
var fala := Label3D.new()
var t := 0.0
var correndo := false
var _fala_t := 0.0


func _ready() -> void:
	add_child(visual)
	m = Personagens.apontador()
	m.raiz.scale = Vector3.ONE * 1.3
	visual.add_child(m.raiz)
	visual.scale.x = -1.0  # chega pela direita, olhando pro Chapéu
	fala.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	fala.font_size = 56
	fala.pixel_size = 0.006
	fala.outline_size = 14
	fala.modulate = Color(0.55, 0.08, 0.1)
	fala.position.y = 1.9
	fala.width = 700
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.visible = false
	add_child(fala)


func _process(delta: float) -> void:
	t += delta
	_fala_t -= delta
	fala.visible = _fala_t > 0.0
	var passo := 16.0 if correndo else 5.0
	m.corpo.position.y = Personagens._A_CORPO + absf(sin(t * passo * 0.5)) * (0.08 if correndo else 0.02)
	m.corpo.rotation.z = sin(t * passo * 0.5) * (0.08 if correndo else 0.03)
	for i in m.pernas.size():
		m.pernas[i].rotation.z = sin(t * passo + i * PI) * (0.7 if correndo else 0.15)
	if not correndo and main and is_instance_valid(main.borracha):  # parado, fica de olho no Chapéu
		var d: Vector3 = main.borracha.global_position - global_position
		if absf(d.x) > 0.3:
			Personagens.virar(visual, signf(d.x), minf(1.0, 6.0 * delta))
		m.rosto.olhar = Vector2(0.0, clampf(d.y / 3.0, -1.0, 1.0))


## Espera presa a ele: se ele for tirado da fase (volta ao checkpoint), a ação para junto.
func _pausa(s: float) -> void:
	await create_tween().tween_interval(s).finished


func falar(texto: String, segundos := 2.0) -> void:
	fala.text = texto
	_fala_t = segundos
	m.rosto.expressar("risada", segundos)
	m.rosto.falar(minf(segundos, 0.3 + texto.length() * 0.06))


## Passa correndo em linha reta de `de` até `ate`, aos pulos, e some.
func correr(de: Vector3, ate: Vector3, segundos: float) -> void:
	global_position = de
	correndo = true
	Personagens.virar(visual, signf(ate.x - de.x), 1.0)
	m.rosto.expressar("risada")
	var tw := create_tween()
	tw.tween_property(self, "global_position", ate, segundos)
	await tw.finished
	queue_free()


## Volta no meio da fase: corre até cada alvo, dá uma cabeçada no chão e dali sai um bicho arengueiro.
## alvos: [[posição, tipo do bicho], ...]
func atacar(alvos: Array) -> void:
	var chegada := global_position
	global_position = chegada + Vector3(6, 4, 0)
	await _ir(chegada, 1.0)
	falar(Tema.TEXTOS.apontador, 3.0)
	Musica.sfx("risada", 0.0)
	await _pausa(2.2)
	for alvo in alvos:
		await _ir(alvo[0] + Vector3(0.9, 0.0, 0), 0.6)
		await _cabecada(alvo[0], alvo[1])
	falar(Tema.TEXTOS.risada, 1.5)
	Musica.sfx("risada", 0.0)
	await _pausa(0.8)
	await _ir(global_position + Vector3(10, 3, 0), 1.0)
	queue_free()


func _ir(destino: Vector3, segundos: float) -> void:
	correndo = true
	Personagens.virar(visual, signf(destino.x - global_position.x + 0.001), 1.0)
	var tw := create_tween()
	tw.tween_property(self, "global_position", destino, segundos).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tw.finished
	correndo = false


func _cabecada(alvo: Vector3, tipo: String) -> void:
	Personagens.virar(visual, signf(alvo.x - global_position.x + 0.001), 1.0)
	m.rosto.expressar("bravo")
	var tw := create_tween()  # empina e bate a cabeça no chão
	tw.tween_property(m.corpo, "rotation:z", 0.35, 0.2)
	tw.tween_property(m.corpo, "rotation:z", -0.45, 0.08)
	await tw.finished
	Musica.sfx("pouso", 0.0)
	main.criar_rabisco(alvo, tipo)
	await _pausa(0.4)
	m.rosto.expressar(m.rosto.padrao)
