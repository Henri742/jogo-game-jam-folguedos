class_name Traco
extends RigidBody3D
## Um desenho de caneta: uma fita colorida do chapéu de Guerreiro, corpo físico preso ao plano da folha.

const ESPESSURA := 0.12
const PROFUNDIDADE := 0.3
const LARGURA_FITA := 0.2  # o desenho da fita é mais largo que a colisão, pra listras e trama aparecerem

var comprimento := 0.0
var tinta := 0.0  # quanto a fita recupera ao puxar ele de volta
var sugado := false


var _locais := PackedVector3Array()


## Distância de um ponto do mundo até o desenho (segue o desenho se ele caiu ou girou).
func distancia(p: Vector3) -> float:
	var menor := INF
	for i in range(_locais.size() - 1):
		var a := to_global(_locais[i])
		var b := to_global(_locais[i + 1])
		menor = minf(menor, Geometry3D.get_closest_point_to_segment(p, a, b).distance_to(p))
	return menor


func montar(pontos: PackedVector3Array) -> void:
	add_to_group("traco")
	collision_layer = 4
	# não inclui a Borracha (2): no Jolt ela é cinemática (massa infinita) e arremessaria o desenho
	# só de encostar; quem empurra desenho é Borracha._empurrar, com força controlada.
	collision_mask = 1 | 4 | 8 | 16  # 16 = tampa em cima da cabeça dela (Borracha.cabeca): o desenho fica ali
	axis_lock_linear_z = true
	axis_lock_angular_x = true
	axis_lock_angular_y = true
	continuous_cd = true
	var fisica := PhysicsMaterial.new()
	fisica.friction = 0.9
	physics_material_override = fisica
	var centro := Vector3.ZERO
	for p in pontos:
		centro += p
	centro /= pontos.size()
	position = centro
	for p in pontos:
		_locais.append(p - centro)
	Tema.fita()  # cada fita sai com outra combinação de cores
	var m := Modelos.mat_fita(Tema.cores_fita(Tema._fita))
	comprimento = 0.0
	for i in range(pontos.size() - 1):
		var a := pontos[i] - centro
		var b := pontos[i + 1] - centro
		var d := b - a
		var l := d.length()
		comprimento += l
		var meio := (a + b) / 2.0
		var ang := atan2(d.y, d.x)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(l + ESPESSURA * 0.5, ESPESSURA + 0.03, 0.6)  # folga: o Jolt deixa afundar ~0,015 no contato
		cs.shape = bs
		cs.position = meio
		cs.rotation.z = ang
		add_child(cs)
	# o desenho: uma tira de fita chapada, com um contorno preto atrás (xilogravura)
	for camada in [[LARGURA_FITA + 0.05, Modelos.mat_linha(Color(0.07, 0.07, 0.07)), -0.02], [LARGURA_FITA, m, 0.0]]:
		var im := ImmediateMesh.new()
		Modelos.tiras(im, [_locais], camada[0], camada[1], camada[2])
		var mi := MeshInstance3D.new()
		mi.mesh = im
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	mass = maxf(0.3, comprimento * 0.6)
