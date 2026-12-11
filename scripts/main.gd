extends Node3D
## Monta a fase (Lagoa Mundaú, Sertão do São Francisco e Velho Chico em Penedo) e cuida
## do fluxo: dicas das Pastorinhas, coletáveis e habilidades, checkpoints (guardam o estado da fase),
## morte, o fuá do Boi e o fim.

const PAPEL_SHADER := """
shader_type spatial;
render_mode specular_disabled;
uniform vec4 papel : source_color;  // céu
uniform vec4 pauta : source_color;  // mar (Lagoa) ou terra do cânion (Sertão), na parte de baixo da tela
uniform float ondas = 1.0;          // 1 = ondinhas de mar, 0 = camadas de pedra
uniform float horizonte = 1.6;      // y do mundo onde o céu encontra o mar/terra
varying vec3 mundo;
float acaso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
// xilogravura: céu chapado com marcas da goiva; embaixo, mar com ondinhas ou pedra em camadas
void fragment() {
	float baixo = 1.0 - smoothstep(horizonte, horizonte + fwidth(mundo.y), mundo.y);
	vec3 c = mix(papel.rgb, pauta.rgb, baixo);
	float fy = mundo.y * 3.0 + 0.35 * sin(mundo.x * 0.6 + floor(mundo.y * 3.0));
	vec2 cel = vec2(floor(mundo.x * 1.2 + acaso(vec2(floor(fy), 3.0)) * 7.0), floor(fy));
	float d = abs(fract(fy) - 0.5);
	float risco = (1.0 - smoothstep(0.035, 0.035 + fwidth(fy), d)) * step(0.62, acaso(cel));
	c = mix(c, c * 0.8, risco * (1.0 - baixo));
	float onda = abs(fract(mundo.x * 0.8 + 0.25 * sin(mundo.y * 9.0)) - 0.5);
	float faixa = abs(fract(mundo.y * 1.6) - 0.5);
	float marca = mix(1.0 - smoothstep(0.06, 0.06 + fwidth(mundo.y * 1.6), faixa),
		(1.0 - smoothstep(0.05, 0.05 + fwidth(mundo.y * 1.6), faixa)) * step(0.3, onda), ondas);
	c = mix(c, c * 0.7 + vec3(0.25) * ondas, marca * baixo * 0.6);
	c = mix(c, vec3(0.07), (1.0 - smoothstep(0.02, 0.02 + fwidth(mundo.y), abs(mundo.y - horizonte))));
	float grao = acaso(floor(mundo.xy * 70.0));
	ALBEDO = c * (0.97 + 0.03 * grao);
}
"""

# [x_inicio, x_fim, chave do texto, ação mostrada, onde a placa é desenhada, forma, cor]
const ZONAS_DICA := [
	[0.0, 9.0, "dica_andar", "andar", Vector3(5.5, 3.3, 0), "nuvem", Color(0.95, 0.5, 0.1)],
	[11.0, 16.0, "dica_pular", "pular", Vector3(15.5, 3.3, 0), "estrela", Color(0.2, 0.7, 0.3)],
	[19.0, 24.5, "dica_beirada", "cima", Vector3(21.0, 3.6, 0), "flor", Color(0.55, 0.3, 0.85)],
	[29.5, 34.5, "dica_desenhar", "desenhar", Vector3(36.5, 5.8, 0), "nuvem", Color(0.1, 0.6, 0.75)],
	[47.0, 52.5, "dica_tinta", "sugar", Vector3(53.0, 6.0, 0), "onda", Color(0.08, 0.22, 0.85)],
	[60.0, 64.0, "dica_atacar", "atacar", Vector3(63.0, 5.8, 0), "flor", Color(0.85, 0.6, 0.05)],
	[79.0, 85.0, "dica_medalhas_inicio", "desenhar", Vector3(84.0, 6.6, 0), "nuvem", Color(0.85, 0.55, 0.05)],
]
var _zonas_feitas := {}  # placa de tutorial que o Chapéu já passou não volta mais
# Fase única, 3 mapas longos: Lagoa (-24..150, subchefe Siri-Rei), Sertão (150..285, subchefe Calango-Rei)
# e Velho Chico (285..410, jangadas, morcegos e a arena do Boi no fim).
const CHECKPOINTS := [Vector3(1.5, 0.05, 0), Vector3(27, 2.45, 0), Vector3(43, 2.45, 0), Vector3(61, 2.45, 0),
	Vector3(100, 2.45, 0), Vector3(124, 2.45, 0), Vector3(151, 2.45, 0), Vector3(164, 2.45, 0), Vector3(187, 2.45, 0),
	Vector3(211.5, 2.45, 0), Vector3(254, 2.45, 0), Vector3(287, 2.45, 0), Vector3(336.8, 2.45, 0), Vector3(357, 2.45, 0),
	Vector3(380, 2.45, 0)]
# [posição, tipo]: siris na Lagoa; calango e mandacaru no Sertão; morcegos no Velho Chico; os "_rei" são subchefes
# o primeiro bicho só aparece depois da placa de bater (x 60): antes disso o Chapéu só aprende a andar, pular e desenhar
const INIMIGOS := [[Vector3(66.5, 2.45, 0), "siri"],
	[Vector3(75, 2.45, 0), "siri"], [Vector3(80, 3.65, 0), "siri_duro"], [Vector3(88, 2.45, 0), "siri"],
	[Vector3(104, 2.45, 0), "siri"], [Vector3(117, 2.45, 0), "siri_duro"], [Vector3(139, 2.45, 0), "siri_rei"],
	[Vector3(155, 2.45, 0), "calango"], [Vector3(159.5, 2.45, 0), "mandacaru"],
	[Vector3(218, 2.45, 0), "calango"], [Vector3(231.5, 3.65, 0), "mandacaru_florido"],
	[Vector3(237.5, 2.45, 0), "calango_vermelho"], [Vector3(250.5, 2.45, 0), "mandacaru"],
	[Vector3(272, 2.45, 0), "calango_rei"],
	[Vector3(307, 5.0, 0), "morcego"], [Vector3(342.5, 5.0, 0), "morcego"], [Vector3(346, 5.5, 0), "morcego"],
	[Vector3(365, 2.45, 0), "calango_vermelho"], [Vector3(368, 5.0, 0), "morcego"], [Vector3(371, 2.45, 0), "siri_duro"]]
## Subchefes: [x da entrada, x da saída, chave do nome]. Porteira na saída desde o começo; a da entrada fecha
## quando o Chapéu entra; as duas abrem quando o bicho grande cai (e ele deixa uma medalha).
const SUBCHEFES := [[128.0, 146.0, "subchefe_lagoa"], [260.0, 282.0, "subchefe_sertao"]]
const GATILHO_APONTADOR := 169.4
# onde o Boi dá cabeçada no chão e acorda um bicho (já as variações mais fortes)
const ALVOS_APONTADOR := [[Vector3(172, 2.45, 0), "calango_vermelho"], [Vector3(176, 2.45, 0), "calango"],
	[Vector3(180.5, 2.45, 0), "mandacaru_florido"]]
const X_GRADE := 185.0
# arena da batalha final com o Boi: a porteira fecha atrás do Chapéu quando ele entra
const ARENA := [385.0, 407.0]
const X_FIM := 407.0
# o buraco gigante (maior que a tela): só dá pra atravessar com o Rascunho
const VAO := [192.0, 210.0]
# rio largo do Velho Chico: só passa de jangada (vai e volta) — [x0, x1 do buraco]
const RIOS := [[292.0, 302.0], [322.0, 332.0], [345.0, 355.0]]
# estrelinhas: no caminho, em cima dos buracos (precisa de ponte) e umas difíceis (pulo duplo)
const ESTRELAS := [
	Vector3(3, 0.8, 0), Vector3(6.5, 0.8, 0), Vector3(9.5, 1.6, 0), Vector3(15.25, 1.8, 0), Vector3(18, 0.8, 0),
	Vector3(20.5, 1.6, 0), Vector3(25.5, 3.2, 0), Vector3(30.8, 4.4, 0), Vector3(31.8, 5.9, 0), Vector3(36, 3.4, 0),
	Vector3(37.5, 3.8, 0), Vector3(39, 3.4, 0), Vector3(44.5, 3.2, 0), Vector3(47, 3.2, 0), Vector3(49.5, 4.0, 0),
	Vector3(56, 4.0, 0), Vector3(58, 3.4, 0),
	# Lagoa, segunda metade
	Vector3(63, 3.2, 0), Vector3(67.5, 3.4, 0), Vector3(72, 3.2, 0), Vector3(74.8, 4.6, 0), Vector3(79, 4.4, 0),
	Vector3(83, 4.4, 0), Vector3(86, 3.2, 0), Vector3(95.5, 4.6, 0), Vector3(102, 3.2, 0), Vector3(106, 3.2, 0),
	Vector3(111, 5.6, 0), Vector3(115, 3.2, 0), Vector3(121.2, 3.8, 0), Vector3(126, 3.2, 0),
	# Sertão
	Vector3(152, 3.2, 0), Vector3(156.5, 3.6, 0), Vector3(161, 3.2, 0),
	Vector3(163, 3.4, 0), Vector3(169, 4.2, 0), Vector3(174, 3.2, 0), Vector3(178, 4.4, 0), Vector3(182, 3.2, 0),
	Vector3(186, 3.4, 0), Vector3(196, 4.2, 0), Vector3(201, 4.6, 0), Vector3(206, 4.2, 0), Vector3(212, 3.2, 0),
	Vector3(214, 3.2, 0), Vector3(216, 3.2, 0), Vector3(220.5, 4.2, 0), Vector3(230, 5.2, 0), Vector3(236, 3.4, 0),
	Vector3(244, 4.4, 0), Vector3(250, 3.4, 0), Vector3(256, 3.4, 0),
	# Velho Chico
	Vector3(290, 3.2, 0), Vector3(297, 4.4, 0), Vector3(305, 3.2, 0), Vector3(310, 3.4, 0), Vector3(318, 5.6, 0),
	Vector3(327, 5.2, 0), Vector3(336, 3.2, 0), Vector3(342, 3.2, 0), Vector3(350, 4.4, 0), Vector3(358, 3.2, 0),
	Vector3(363, 3.4, 0), Vector3(370, 3.2, 0), Vector3(376.5, 4.0, 0), Vector3(380, 3.2, 0),
]
# carretel: só se compra na casinha, 1 medalha cada; medalha sai dos quebra-cabeças escondidos (SEGREDOS) e dos subchefes
const TINTA_POR_CARRETEL := 20.0  # Caneta.TINTA_TETO = TINTA_MAX + Loja.CARRETEIS * isto
## Lugares secretos lá no alto (fora da tela; umas fitinhas penduradas entregam): [x0, x1, topo, tipo do Enigma]
const SEGREDOS := [[85.0, 89.8, 8.6, "zabumba"], [249.6, 255.4, 9.0, "candeeiro"], [338.6, 343.4, 8.6, "carranca"]]
## Casinhas da Mestra (lojinha de roupa, cordel e carretel), em canto sem bicho; ↑ na porta entra.
const CASAS := [Vector3(29.6, 2.4, 0), Vector3(166.5, 2.4, 0), Vector3(333.4, 2.4, 0)]
# tubinhos de tinta perto de onde precisa desenhar: nunca fica sem tinta pra seguir
const TUBOS := [Vector3(33, 3.1, 0), Vector3(50.8, 3.1, 0), Vector3(90.5, 3.1, 0), Vector3(190.2, 3.1, 0),
	Vector3(239.5, 3.1, 0), Vector3(290.5, 3.1, 0), Vector3(373, 3.1, 0)]
# habilidades que ficam pra sempre (nem a morte tira)
const HABILIDADES := [["rascunho", Vector3(188.6, 3.1, 0)]]
# molas: pulo duplo só por um tempo, nos trechos com estrelinha alta; a mola volta pro lugar
const MOLAS := [Vector3(28.6, 3.1, 0), Vector3(176.0, 3.1, 0), Vector3(313.5, 3.7, 0)]
const MOLA_DURACAO := 12.0
# saiu do mapa (escada de rascunho por cima das paredes): a fita pega e põe no chão
const TETO := 14.0
const PAREDES := [-24.0, 410.0]

var camera := Camera3D.new()
var borracha: Borracha
var caneta: Caneta
var hud: Hud
var vidas := 3
var checkpoint_i := 0
var em_jogo := false
var fim := false
var estrelas := 0  # moeda da lojinha de roupas (Loja)
var loja: Loja
var medalhas := 0  # moeda rara: 1 medalha = 1 carretel na casinha
var _portas: Array[Label3D] = []
var _dica_estrela_dada := false
var habilidades := {}
var mola := 0.0  # segundos de pulo duplo que faltam
var _carregando := false  # a fita está trazendo a Borracha de volta
var coletaveis: Array[Coletavel] = []
var placas: Array[Node3D] = []  # checkpoints: placa que gira e mostra o Chapéu
var grade: StaticBody3D
var apontador_estado := 0  # 0 = não veio, 1 = atacando, 2 = foi embora
var chefe_estado := 0  # batalha final: 0 = não começou, 1 = lutando, 2 = Boi amansado
var _chefe: Apontador
var _portao_arena: StaticBody3D
var _sub_entrada: Array = []
var _sub_saida: Array = []
var _sub_estado: Array = []
var _mundo_visto := -1
var _apontador: Apontador
var _salvo := {}  # estado da fase no último checkpoint (ver _salvar)
var _dica_tubo_dada := false
var _args := {}
var _t_musica := 0.0
var _dica_sugar_dada := false
var folha: MeshInstance3D  # fundo de papel preso à câmera
var bandeirolas: Sprite3D
var _tremor := 0.0
var _cena_x := NAN
var _cena_y := 3.6
var _cena_tam := 8.5  # zoom da câmera na cena (menor = mais perto)
var _festa: Array[Dictionary] = []  # barracas, fogueira e bandeirolas que o Boi derruba
var _loja_vista := false  # já entrou e viu o tutorial da loja (salvo)
var _loja_chamou := false
var _decor: Array = []  # [sprite, x, y da base] do cenário de perto
var _pedras: Array[Sprite3D] = []  # pedras de perto: o Chapéu faz sombra nelas quando passa na frente
var _sombra_pedra: MeshInstance3D
var _fundos: Array[Node3D] = []  # coisas de longe de cada mundo (presas à câmera)
var _sois: Array[Node3D] = []
var _volta := -INF  # parede de quando muda de mundo: não dá pra voltar e a câmera não mostra o mundo de trás
var enigmas_feitos := {}  # tipo -> true (salas de desafio vencidas)
var _n_fixos := 0  # colecionáveis do mapa; os de depois (medalhas que caem) não entram no save


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=")
		_args[p[0]] = p[1] if p.size() > 1 else ""
	_ambiente()
	_montar_fase()
	_n_fixos = coletaveis.size()
	_assentar_cenario()
	borracha = Borracha.new()
	borracha.main = self
	add_child(borracha)
	borracha.global_position = CHECKPOINTS[0]
	caneta = Caneta.new()
	caneta.main = self
	add_child(caneta)
	hud = Hud.new()
	hud.main = self
	add_child(hud)
	if Save.carregar_ao_entrar and get_tree().current_scene == self:
		_carregar_save()
	camera.global_position = Vector3(borracha.global_position.x, 3.0, 20.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if _args.has("x"):
		borracha.global_position = Vector3(float(_args.x), float(_args.get("y", "3")), 0)
		camera.global_position.x = borracha.global_position.x
	_comecar()
	if _args.has("sacar"):  # print com o lápis na mão
		borracha._sacar()
	if _args.has("poderes"):  # print com os cordéis de poder comprados
		for i in 3:
			loja.cordeis[i] = true
	if _args.has("captura"):
		_capturar(_args.captura, float(_args.get("espera", "2")))


# ---------------------------------------------------------------- montagem

func _ambiente() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Tema.PAPEL
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.6
	we.environment = e
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.basis = Basis.looking_at(Vector3(0.35, -0.6, -0.7).normalized(), Vector3.UP)
	sol.light_energy = 0.55
	sol.shadow_enabled = true
	sol.shadow_opacity = 0.45
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 40.0
	add_child(sol)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.5
	camera.near = 0.1
	camera.far = 60.0
	add_child(camera)
	camera.current = true
	# a folha acompanha a câmera; as pautas ficam presas ao mundo (usam Y do mundo)
	folha = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(24, 14)
	folha.mesh = q
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = PAPEL_SHADER
	sm.shader = sh
	sm.set_shader_parameter("papel", Tema.MUNDOS[0][2])
	sm.set_shader_parameter("pauta", Tema.MUNDOS[0][3])
	sm.set_shader_parameter("ondas", 1.0)
	folha.material_override = sm
	folha.position = Vector3(0, 0, -20.8)
	camera.add_child(folha)


func _montar_fase() -> void:
	_cenario()
	_criar_guias()
	_bloco(-27, -24, 12)
	_bloco(-24, 14, 0)  # o arraial da festa fica à esquerda do começo
	_bloco(16.5, 24, 0)
	_bloco(24, 34, 2.4)
	_bloco(41, 52, 2.4)
	# Lagoa, segunda metade: palafitas, um degrau, buraco de ponte e a arena do Siri-Rei
	_bloco(60, 73, 2.4)
	_bloco(75.5, 84, 3.6)
	_bloco(84, 92, 2.4)
	_bloco(99, 108, 2.4)  # 92-99: ponte de fita
	_bloco(108, 114, 4.8)
	_bloco(114, 120, 2.4)
	_bloco(122.5, VAO[0], 2.4)  # arena do Siri-Rei, depois o Sertão
	_bloco(VAO[1], 224, 2.4)
	_bloco(227, 234, 3.6)  # buraquinho de pulo e um degrau
	_bloco(234, 241, 2.4)
	_bloco(247, RIOS[0][0], 2.4)  # 241-247: buraco de ponte de fita; arena do Calango-Rei; começa o Velho Chico
	# Velho Chico: rios largos com jangada, barranco alto
	_bloco(RIOS[0][1], 312, 2.4)
	_bloco(312, 316, 3.6)
	_bloco(316, RIOS[1][0], 4.8)
	_bloco(RIOS[1][1], RIOS[2][0], 2.4)
	_bloco(RIOS[2][1], 375, 2.4)
	_bloco(377.5, ARENA[1], 2.4)
	_bloco(ARENA[1], ARENA[1] + 3.0, 12)
	for r in RIOS:
		_jangada(r[0], r[1])
	for i in SUBCHEFES.size():
		_sub_saida.append(_portao(SUBCHEFES[i][1]))
		_sub_entrada.append(null)
		_sub_estado.append(0)
	for p in CHECKPOINTS:
		_placa(p)
	for p in INIMIGOS:
		criar_rabisco(p[0], p[1])
	loja = Loja.new()
	loja.main = self
	add_child(loja)
	for c in CASAS:
		var casa := Personagens.desenho("casinha", 0.013, Vector2(110, 196), 0.0)
		casa.position += c + Vector3(0, 0, -0.45)
		add_child(casa)
		var placa := Label3D.new()  # letreiro da tabuleta, em letra de cordel
		placa.text = Tema.TEXTOS.casa_placa
		placa.font = load("res://arte/fontes/xilosa.ttf")
		placa.font_size = 64
		placa.pixel_size = 0.0042
		placa.outline_size = 0
		placa.modulate = Color(0.76, 0.28, 0.17)
		placa.position = c + Vector3(0, 1.40, -0.38)
		add_child(placa)
		var l := Label3D.new()
		l.text = Tema.TEXTOS.casa_entrar
		l.font_size = 44
		l.pixel_size = 0.005
		l.outline_size = 12
		l.modulate = Tema.DOODLE
		l.position = c + Vector3(0, 3.0, 0.2)
		l.visible = false
		add_child(l)
		l.add_to_group("aviso_botao")
		_portas.append(l)
	for sg in SEGREDOS:
		_segredo(sg)
	_grade()
	for p in ESTRELAS:
		_coletavel("estrela", p)
	for p in TUBOS:
		_coletavel("tubo", p)
	for h in HABILIDADES:
		_coletavel(h[0], h[1])
	for p in MOLAS:
		_coletavel("mola", p)
	for i in range(1, Tema.MUNDOS.size()):
		_estandarte(i)


## Estandarte na entrada de cada mundo, com o nome do folguedo, como capa de cordel.
func _estandarte(i: int) -> void:
	var x: float = Tema.MUNDOS[i][0]
	var l := Label3D.new()
	l.text = Tema.TEXTOS[Tema.MUNDOS[i][1]]
	l.font = Cordel.titulo_fonte  # letra de cordel, como os cartões
	l.font_size = 110
	l.pixel_size = 0.006
	l.modulate = Cordel.ENCARNADO
	l.outline_size = 26
	l.outline_modulate = Cordel.PAPEL
	l.position = Vector3(x + 6.5, 5.4, -0.5)  # longe da barreira, inteiro na tela
	add_child(l)
	var largura := l.text.length() * 0.62 + 1.2  # tabuleta de papel atrás do nome, com moldura de tinta
	for k in 2:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(largura + 0.24 * (1 - k), 1.35 + 0.24 * (1 - k))
		q.mesh = qm
		var mt := StandardMaterial3D.new()
		mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mt.albedo_color = Cordel.TINTA if k == 0 else Cordel.PAPEL
		q.material_override = mt
		q.position = l.position + Vector3(0, 0, -0.06 + k * 0.02)
		add_child(q)

## Plataforma escondida no alto com o varal-quebra-cabeça; resolvido, desce uma medalha.
func _segredo(sg: Array) -> void:
	_bloco(sg[0], sg[1], sg[2], sg[2] - 0.4)
	var q := Enigma.new()
	q.tipo = sg[3]
	q.position = Vector3(sg[0] + 0.6, sg[2], -0.1)
	add_child(q)
	for i in 5:  # fitinhas penduradas: a única pista lá de baixo
		var f := Modelos.caixa(Vector3(0.05, 0.7 + i % 3 * 0.25, 0.01), Tema.FITAS[i % Tema.FITAS.size()])
		f.position = Vector3(sg[0] + 0.5 + i * 0.9, sg[2] - 0.75 - i % 3 * 0.12, 0.1)
		add_child(f)
	q.resolvido.connect(func():
		enigmas_feitos[sg[3]] = true
		_coletavel("medalha", Vector3(sg[0] + 2.0, sg[2] + 1.0, 0))
		_salvar())


## Coração que cai de bicho: fora da lista do save (não é do mapa) e some se ninguém pegar.
func soltar_coracao(p: Vector3) -> void:
	var c := Coletavel.criar("coracao", p)
	c.pego.connect(pegar)
	add_child.call_deferred(c)
	get_tree().create_timer(12.0, false).timeout.connect(func():
		if is_instance_valid(c) and c.ativo:
			c.queue_free())


func _coletavel(tipo: String, p: Vector3) -> void:
	var c := Coletavel.criar(tipo, p)
	c.pego.connect(pegar)
	add_child(c)
	coletaveis.append(c)


## Plataforma: bloco preto entalhado, como a madeira da xilogravura, com cortes claros na frente.
func _bloco(x0: float, x1: float, topo: float, base := -6.0) -> void:
	var w := x1 - x0
	var h := topo - base
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.position = Vector3((x0 + x1) / 2.0, (topo + base) / 2.0, 0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w, h, 1.0)
	cs.shape = bs
	sb.add_child(cs)
	sb.add_child(Modelos.caixa(Vector3(w, h, 0.9), Tema.CHAO[Tema.mundo(x0 + 0.5)]))
	var tinta := Modelos.mat_linha(Tema.CONTORNO)
	# a linha de cima fica toda abaixo da superfície: na frente de tudo, ela cobria a parte de baixo
	# dos desenhos deitados no chão e parecia que eles afundavam
	for linha in [[Vector3(0, h / 2.0 - 0.035, 0), Vector3(w, 0.07, 0.02)], [Vector3(-w / 2.0, 0, 0), Vector3(0.05, h, 0.02)], [Vector3(w / 2.0, 0, 0), Vector3(0.05, h, 0.02)]]:
		var l := Modelos.caixa(linha[1], Color.WHITE, tinta)
		l.position = linha[0] + Vector3(0, 0, 0.46)
		sb.add_child(l)
	# hachura leve de lápis na frente
	var im := ImmediateMesh.new()
	var hach := []
	var x := -w / 2.0 + 0.4
	while x < w / 2.0 - 0.2:
		hach.append([Vector3(x, h / 2.0 - 0.25, 0), Vector3(x - 0.35, h / 2.0 - 0.8, 0)])
		x += 0.45
	Modelos.tiras(im, hach, 0.035, Modelos.mat_linha(Tema.CORTE), 0.455)  # cortes da goiva
	var mi := MeshInstance3D.new()
	mi.mesh = im
	sb.add_child(mi)
	add_child(sb)


## Cenário: coisas de perto (presas no mundo, atrás do chão) e de longe (presas à câmera, com parallax).
## [svg, metros por unidade, x, y da base, mundo] — a base do desenho fica embaixo, no meio.
const CENARIO := [
	["coqueiro", 0.016, -4.0, -0.3], ["palafita", 0.015, 9.0, -0.3], ["coqueiro", 0.016, 18.0, -0.3],
	["coqueiro", 0.014, 28.0, 2.1], ["palafita", 0.015, 38.0, 2.1], ["coqueiro", 0.016, 46.5, 2.1],
	["pedra", 0.01, 63.0, 2.1], ["pedra", 0.016, 72.0, 2.1], ["pedra", 0.012, 84.0, 2.1],
	["pedra", 0.009, 93.0, 2.1], ["pedra", 0.02, 123.0, 2.1], ["pedra", 0.013, 128.0, 2.1],
	["pedra", 0.015, 146.0, 2.1], ["pedra", 0.011, 162.0, 2.1], ["pedra", 0.022, 178.0, 2.1], ["pedra", 0.014, 188.0, 2.1],
]


## As Pastorinhas (Mestra encarnada e Contramestra azul) ficam paradas nos seus cantos do mapa, dançando
## no lugar; é delas que saem as dicas do começo (o balão do HUD aponta pra quem fala, se estiver na tela).
var guias: Array[Dictionary] = []
const GUIAS_POS := [Vector3(-2.5, 0.0, -0.2), Vector3(24.7, 2.4, -0.2)]
const _U_PASTORA := 0.0092  # ~1,1 m de altura


func _criar_guias() -> void:
	for i in 2:
		var raiz := Node3D.new()
		raiz.add_child(Personagens.desenho("pastorinha_mestra" if i == 0 else "pastorinha_contra", _U_PASTORA, Vector2(40, 114), 0.0))
		var boca := Personagens.desenho("boca_o", 0.0016, Vector2(30, 20), 0.01)
		boca.position.y += (114 - 45.5) * _U_PASTORA
		boca.visible = false
		raiz.add_child(boca)
		raiz.position = GUIAS_POS[i]
		add_child(raiz)
		guias.append({"raiz": raiz, "boca": boca, "y": raiz.position.y})


## Altura do chão em x (procura de um pouco acima de y pra baixo); NAN se ali for buraco.
func _chao_em(x: float, y: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + 2.5, 0), Vector3(x, y - 6.0, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else NAN


func _guias_seguir(_delta: float) -> void:
	if guias.is_empty() or not is_instance_valid(borracha):
		return
	var tt := Time.get_ticks_msec() / 1000.0
	var bx := borracha.global_position.x
	var fala := 0 if absf(bx - GUIAS_POS[0].x) < absf(bx - GUIAS_POS[1].x) else 1  # fala a mais perto
	for i in guias.size():
		var g: Dictionary = guias[i]
		var r: Node3D = g.raiz
		r.position.y = g.y + absf(sin(tt * 4.0 + i)) * 0.06
		r.scale.x = -1.0 if bx < r.position.x else 1.0  # olha pro Chapéu
		g.boca.visible = hud._falando > 0.0 and i == fala and fmod(tt, 0.24) < 0.12
	var p: Vector3 = guias[fala].raiz.global_position + Vector3(0, 0.8, 0)
	hud.guia_tela = camera.unproject_position(p) if absf(p.x - camera.global_position.x) < 7.5 else Vector2.INF


func _cenario() -> void:
	for c in CENARIO:
		var tex: Texture2D = load("res://arte/2d/%s.svg" % c[0])
		var meio := tex.get_size() / 4.0
		var s := Personagens.desenho(c[0], c[1], Vector2(meio.x, meio.y * 2.0), 0.0)
		s.position += Vector3(c[2], c[3], -0.6)
		s.modulate = Color(0.74, 0.76, 0.84)  # meio-fundo: mais escuro e azulado que o mapa, que é onde se pisa
		add_child(s)
		_decor.append([s, c[2], c[3]])
	# o arraial da festa no começo: o Boi derruba tudo na abertura
	for f in [["barraca", 0.016, Vector2(80, 150), -19.0, -0.4], ["fogueira", 0.013, Vector2(50, 106), -14.5, -0.3],
			["barraca", 0.016, Vector2(80, 150), -9.5, -0.4], ["bandeirolas", 0.02, Vector2(150, 0), -15.0, -0.5],
			["bandeirolas", 0.02, Vector2(150, 0), -5.0, -0.5], ["bandeirolas", 0.02, Vector2(150, 0), 3.0, -0.5]]:
		var s := Personagens.desenho(f[0], f[1], f[2], 0.0)
		s.position += Vector3(f[3], 4.2 if f[0] == "bandeirolas" else 0.0, f[4])
		add_child(s)
		_festa.append({"tipo": f[0], "no": s, "x": f[3], "caiu": false})
		if f[0] == "bandeirolas":  # postes ficam em pé quando o Boi derruba o varal
			Personagens.postes_bandeirola(self, s, f[1], 0.0)
	bandeirolas = _festa[-1].no
	# de longe: jangadas no mar (Lagoa) e paredões do cânion (Sertão), com o sol de cordel
	for i in Tema.MUNDOS.size():
		var f := Node3D.new()
		f.position.z = -20.7  # na frente do papel (-20.8), atrás do cenário de perto
		camera.add_child(f)
		_fundos.append(f)
		for k in 4:
			var x := -12.0 + k * 12.0
			if i == 0:
				for j in 2:
					var jg := Personagens.desenho("jangada", 0.011 - j * 0.003, Vector2(80, 144), 0.0)
					jg.position = Vector3(x + j * 6.0, -1.5 + j * 0.4, -j * 0.1)
					f.add_child(jg)
			elif i == 1:
				var pd := Personagens.desenho("pedra", 0.008, Vector2(100, 198), 0.0)
				pd.position = Vector3(x + 3.0, -1.0, 0)  # pequenininha no horizonte: está longe
				pd.modulate = Color(0.95, 0.75, 0.6)
				f.add_child(pd)
		for sp in f.get_children():  # longe: cor de verdade, só um tico puxada pro céu, e recortado em papel branco
			sp.modulate = Color(sp.modulate * 0.8 + Tema.MUNDOS[i][2] * 0.2, 1.0)
			f.add_child(_adesivo(sp))
		# o sol fica parado no céu (antes ia junto com o fundo que dá a volta a cada 24 m e pulava/piscava)
		var sol := Personagens.desenho("sol", 0.012 if i == 0 else 0.016, Vector2(75, 75), 0.1)
		sol.position = Vector3(5.0, 1.8 if i == 2 else 2.6, -20.75)  # no Velho Chico o sol já vai se pondo
		camera.add_child(sol)
		_sois.append(sol)


## Cenário de perto pousa no chão que existe embaixo dele (as pedras flutuavam onde o chão era mais baixo);
## em cima de buraco ou rio, some.
func _assentar_cenario() -> void:
	await get_tree().physics_frame
	var espaco := get_world_3d().direct_space_state
	for d in _decor:
		var spr: Sprite3D = d[0]
		var meia: float = spr.get_aabb().size.x * absf(spr.scale.x) * 0.6  # passa um pouco das pontas: nenhum degrau tampa a pedra
		var achou := false
		for dx in [0.0, -1.0, 1.0, -2.0, 2.0, -3.0, 3.0]:  # procura um lugar perto onde a base inteira pisa no mesmo chão
			var x: float = d[1] + dx
			var ys := []
			for px in [x - meia, x - meia * 0.5, x, x + meia * 0.5, x + meia]:
				var hit := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(px, 20, 0), Vector3(px, -7, 0), 1))
				ys.append(-99.0 if hit.is_empty() else hit.position.y)
			if ys.min() > -1.0 and ys.max() - ys.min() < 0.15:
				spr.position.x += dx
				spr.position.y += ys[2] - 0.12 - d[2]  # base só um tico atrás da beira do chão: a pedra aparece inteira
				achou = true
				break
		spr.visible = achou
		if achou and str(spr.texture.resource_path).ends_with("pedra.svg"):
			_pedras.append(spr)


## Sombra do Chapéu jogada na pedra de trás (um pouco pro lado e pra baixo): mostra que a pedra é cenário
## atrás dele, não um obstáculo no caminho.
func _sombra_na_pedra() -> void:
	if not is_instance_valid(borracha):
		return
	if _sombra_pedra == null:
		_sombra_pedra = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.1, 1.5)
		_sombra_pedra.mesh = q
		var g := Gradient.new()
		g.set_color(0, Color(0.08, 0.05, 0.03, 0.7))
		g.set_color(1, Color(0.08, 0.05, 0.03, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = gt
		_sombra_pedra.material_override = m
		add_child(_sombra_pedra)
	var p := borracha.global_position
	var vis := false
	for pd in _pedras:
		var meia := pd.get_aabb().size.x * 0.45
		var cx := pd.global_position.x + pd.get_aabb().get_center().x
		var topo := pd.global_position.y + pd.get_aabb().end.y
		if absf(p.x + 0.25 - cx) < meia and p.y < topo and p.y > topo - pd.get_aabb().size.y - 0.5:
			vis = true
			_sombra_pedra.global_position = Vector3(p.x + 0.25, p.y + 0.65, pd.global_position.z + 0.02)
			break
	_sombra_pedra.visible = vis


## Placa de checkpoint num poste: na frente um "?"; atrás o Chapéu comemorando e um "ARRETADO!".
## Ao passar, ela gira e fica mostrando o lado de trás (_virar_placa).
func _placa(p: Vector3) -> void:
	var raiz := Node3D.new()
	raiz.position = p + Vector3(0, 0, -0.25)
	add_child(raiz)
	var madeira := Color(0.66, 0.45, 0.24)
	var poste := Modelos.cilindro(0.05, 0.06, 1.35, madeira, 8)
	poste.position.y = 0.675
	raiz.add_child(poste)
	var giro := Node3D.new()
	giro.name = "giro"
	giro.position.y = 1.62
	raiz.add_child(giro)
	giro.add_child(Modelos.caixa(Vector3(1.25, 0.8, 0.07), Color(0.99, 0.97, 0.9)))
	var pino := Modelos.cilindro(0.035, 0.035, 0.1, madeira, 8)
	pino.position.y = -0.42
	giro.add_child(pino)
	# atrás (vira pra câmera depois de girar meia volta: o x local fica espelhado)
	Toon.aplicar(giro)
	var foto := Sprite3D.new()  # "foto" chapada: não deforma quando a placa gira
	foto.texture = _foto_borracha()
	foto.pixel_size = 0.78 / FOTO_PX
	foto.rotation.y = PI
	foto.position = Vector3(-0.24, -0.04, -0.045)
	foto.double_sided = false
	giro.add_child(foto)
	giro.add_child(_rotulo("ARRETADO!", Vector3(0.24, 0.14, -0.045), PI, 30, Tema.VERMELHO, true))
	giro.add_child(_rotulo("?", Vector3(0, 0, 0.04), 0.0, 120, Tema.GRAFITE, false))
	placas.append(raiz)
	if placas.size() == 1:  # a do começo já vem virada
		giro.rotation.y = PI
		raiz.set_meta("virada", true)


const FOTO_PX := 512
var _foto: ViewportTexture


## Foto da Borracha de frente fazendo joinha, tirada uma vez num mundo à parte e usada por todas as placas.
func _foto_borracha() -> ViewportTexture:
	if _foto:
		return _foto
	var vp := SubViewport.new()
	vp.size = Vector2i(FOTO_PX, FOTO_PX)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var m := Personagens.borracha()
	m.bracos[1].rotation.z = PI - 0.5  # braço erguido, comemorando
	vp.add_child(m.raiz)
	var luz := DirectionalLight3D.new()
	luz.rotation = Vector3(-0.6, 0.4, 0)
	vp.add_child(luz)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.45
	cam.position = Vector3(0, 0.62, 3)
	vp.add_child(cam)
	_foto = vp.get_texture()
	return _foto


func _rotulo(texto: String, pos: Vector3, giro_y: float, tam: int, cor: Color, marca: bool) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tam
	l.pixel_size = 0.004
	l.modulate = cor
	l.outline_size = 0
	l.double_sided = false
	l.position = pos
	l.rotation.y = giro_y
	if marca:
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = 1.2
		f.variation_transform = Hud.ITALICO
		l.font = f
	return l


func _virar_placa(i: int) -> void:
	var raiz := placas[i]
	if raiz.get_meta("virada", false):
		return
	raiz.set_meta("virada", true)
	var giro: Node3D = raiz.get_node("giro")
	var tw := giro.create_tween()
	tw.tween_property(giro, "rotation:y", PI * 5.0, 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(giro, "scale", Vector3.ONE * 1.25, 0.2)
	tw.parallel().tween_property(giro, "scale", Vector3.ONE, 0.5).set_delay(0.6)


## Grade de lápis que só some quando todos os rabiscos forem apagados.
func _grade() -> void:
	grade = _portao(X_GRADE)


## Porteira de varas: vai do chão até bem acima do teto (escada desenhada não passa por cima; lá em cima a fita pega).
func _portao(px: float) -> StaticBody3D:
	var alta := TETO + 6.0 - 2.4
	var porta := StaticBody3D.new()
	porta.collision_layer = 1
	porta.position = Vector3(px, 2.4, 0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.7, alta, 1)
	cs.shape = bs
	cs.position.y = alta / 2.0
	porta.add_child(cs)
	var im := ImmediateMesh.new()
	var linhas := []
	for i in 7:
		var x := -0.3 + i * 0.1
		var barra := []
		for k in int(alta / 3.0) + 1:
			barra.append(Vector3(x + (0.03 if k % 2 else -0.02), k * 3.0, 0))
		linhas.append(barra)
	var zz := []
	for i in int(alta / 0.2):
		zz.append(Vector3(-0.35 if i % 2 == 0 else 0.35, i * 0.2, 0))
	linhas.append(zz)
	Modelos.tiras(im, linhas, 0.06, Modelos.mat_linha(Tema.GRAFITE), 0.3)
	var mi := MeshInstance3D.new()
	mi.mesh = im
	porta.add_child(mi)
	add_child(porta)
	return porta


## Bicho arengueiro. Sem tipo: o comum do mundo onde ele nasce (siri na Lagoa, calango no Sertão).
func criar_rabisco(p: Vector3, tipo := "") -> void:
	var r := Rabisco.new()
	r.main = self
	r.tipo = tipo if tipo != "" else ("siri" if Tema.mundo(p.x) == 0 else "calango")
	r.position = p  # antes de entrar na árvore: o _ready guarda onde ele nasceu
	add_child(r)


## Poder do cordel i (Loja.PODERES) já comprado.
func poder(i: int) -> bool:
	return loja != null and loja.cordeis.has(i)


## Fita gasta por metro (a Mandinga da Feiticeira corta pela metade).
func custo_fita() -> float:
	return Caneta.CUSTO * (0.7 if poder(3) else 1.0)


func criar_traco(pontos: PackedVector3Array, custo := -1.0) -> void:
	if custo < 0.0:
		custo = custo_fita()
	var t := Traco.new()
	t.montar(pontos)
	t.tinta = t.comprimento * custo  # a fita recupera exatamente o que foi gasto
	add_child(t)


## Contorno de papel branco atrás de um desenho (como figurinha recortada): o que está longe fica
## com cara de recorte colado no fundo, sem precisar ficar transparente.
static func _adesivo(sp: Sprite3D) -> Sprite3D:
	var b := Sprite3D.new()
	b.texture = sp.texture
	b.pixel_size = sp.pixel_size
	b.position = sp.position + Vector3(0, 0, -0.03)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = _SHADER_ADESIVO
	m.set_shader_parameter("tex", sp.texture)
	b.material_override = m
	return b


const _SHADER_ADESIVO := preload("res://scripts/adesivo.gdshader")


# ---------------------------------------------------------------- laço

func _process(delta: float) -> void:
	_sombra_na_pedra()
	_camera(delta)
	_guias_seguir(delta)
	if not em_jogo or fim or loja.aberta or not is_nan(_cena_x):
		return
	var b := borracha
	var x := b.global_position.x
	# dicas por área
	var achou := false
	for z in ZONAS_DICA:
		if x > z[1]:
			_zonas_feitas[z[2]] = true
		elif x >= z[0] and not _zonas_feitas.has(z[2]):
			hud.definir_dica(z[2], z[3], z[4], z[5], z[6])
			achou = true
			break
	if not achou:
		if x > X_GRADE - 4.0 and x < X_GRADE and is_instance_valid(grade) and not _zonas_feitas.has("dica_grade"):
			hud.definir_dica("dica_grade", "atacar", Vector3(X_GRADE - 2.5, 6.0, 0), "nuvem", Color(0.35, 0.35, 0.4))
		else:
			hud.definir_dica("", "")
	if caneta.tinta < 3.0 and not _dica_sugar_dada:
		_dica_sugar_dada = true
		hud.dica_temporaria("dica_sugar", "sugar", 5.0)
	elif caneta.tinta > 20.0:
		_dica_sugar_dada = false
	if mola > 0.0:
		mola -= delta
		if mola <= 0.0:
			Musica.sfx("poof", 0.0)
			hud.dica_temporaria("dica_mola_acabou", "", 3.0)
	if not _carregando and b.estado != "morto" and (b.global_position.y > TETO or x < PAREDES[0] or x > PAREDES[1]):
		_pic_pega()
	# porta das casinhas
	for i in CASAS.size():
		var perto: bool = absf(x - CASAS[i].x) < 0.6 and absf(b.global_position.y - CASAS[i].y) < 0.5 and b.is_on_floor()
		_portas[i].visible = perto
		_portas[i].text = "     entrar"  # o HUD desenha o botão de verdade na frente (grupo aviso_botao)
		if perto and Input.is_action_just_pressed("cima"):
			loja.abrir()
		elif i == 0 and not _loja_vista and not _loja_chamou and absf(x - CASAS[0].x) < 3.0 and b.is_on_floor() 				and get_tree().current_scene == self:
			_loja_chamou = true  # primeira passada: a Mestra apresenta a lojinha e ensina a entrar (sem puxar pra dentro)
			_chamar_loja()
	# checkpoints
	for i in range(checkpoint_i + 1, CHECKPOINTS.size()):
		if x >= CHECKPOINTS[i].x and b.estado != "morto":
			checkpoint_i = i
			_virar_placa(i)
			Musica.sfx("checkpoint", 0.0)
			_salvar()
	# desenho que caiu no buraco devolve a tinta (senão dava pra ficar preso sem tinta)
	for t in get_tree().get_nodes_in_group("traco"):
		if t.global_position.y < -1.0 and not t.sugado:  # todo chão fica acima de 0: abaixo disso é buraco
			caneta.sugar_traco(t)
			hud.dica_temporaria("dica_tinta_volta", "", 2.5)
	# Apontador
	if apontador_estado == 0 and x >= GATILHO_APONTADOR:
		_chamar_apontador()
	if apontador_estado == 1 and not is_instance_valid(_apontador):
		apontador_estado = 2
	if apontador_estado == 2 and is_instance_valid(grade) and _vivos_entre(GATILHO_APONTADOR - 4.0, X_GRADE) == 0:
		_abrir_grade()
	_subchefes(x)
	_apresentar_bichos(x)
	if chefe_estado == 0 and x >= ARENA[0] + 2.0:
		_comecar_batalha()
	if Tema.mundo(x) > _mundo_visto:  # só anuncia indo pra frente (voltar encostado na barreira não conta)
		_anunciar_mundo(Tema.mundo(x))
	# música: luta se tem rabisco perto
	_t_musica -= delta
	if _t_musica <= 0.0 and b.estado != "morto":
		_t_musica = 0.3
		var perto := apontador_estado == 1 or chefe_estado == 1
		for r in get_tree().get_nodes_in_group("rabisco"):
			if r.vivo and absf(r.global_position.x - x) < 12.0:
				perto = true
		if chefe_estado == 1:
			Musica.tocar(Musica.Estado.CHEFE)
		else:
			Musica.tocar(Musica.Estado.LUTA if perto else Musica.Estado.EXPLORAR)


var _olhar := 0.0


func _camera(delta_jogo: float) -> void:
	var delta := delta_jogo / maxf(Engine.time_scale, 0.001)
	var b := borracha
	# posição desenhada (interpolada entre os passos da física): seguir a da física dava tranco no andar
	var pb := b.get_global_transform_interpolated().origin
	_olhar = lerpf(_olhar, b.dir * 1.5, minf(1.0, 3.0 * delta))  # olhar pra frente vira devagar, sem pulo
	var alvo := Vector3(pb.x + _olhar, maxf(pb.y + 1.6, 3.0), 20.0)
	# no rascunho a câmera se afasta e olha pra frente, pra ver o outro lado do buraco
	var rasc: bool = caneta != null and caneta.rascunhando
	var tam := _cena_tam if not is_nan(_cena_x) else (20.0 if rasc else 8.5)
	camera.size = lerpf(camera.size, tam, minf(1.0, 3.0 * delta))
	folha.scale = Vector3.ONE * camera.size / 8.5
	if rasc:
		alvo += Vector3(b.dir * 8.0, 2.5, 0)
	if not is_nan(_cena_x):  # cena da abertura: a câmera segue o fuá
		alvo = Vector3(_cena_x, _cena_y, 20.0)
	var w: Array = Tema.MUNDOS[Tema.mundo(b.global_position.x)]
	var sm := folha.material_override as ShaderMaterial
	var k := minf(1.0, 2.0 * delta)
	sm.set_shader_parameter("papel", (sm.get_shader_parameter("papel") as Color).lerp(w[2], k))
	sm.set_shader_parameter("pauta", (sm.get_shader_parameter("pauta") as Color).lerp(w[3], k))
	sm.set_shader_parameter("ondas", lerpf(sm.get_shader_parameter("ondas"), 0.0 if w[1] == "mundo_sertao" else 1.0, k))
	for i in _fundos.size():  # o fundo de longe anda devagar (parallax) e troca com o mundo
		_fundos[i].visible = Tema.MUNDOS[i] == w
		_sois[i].visible = _fundos[i].visible
		_sois[i].position.y = (2.6 if i < 2 else 1.8) - (camera.global_position.y - 3.0) * 0.9
		_fundos[i].position.x = -fposmod(camera.global_position.x * 0.55, 24.0)  # passa por trás, não acompanha o Chapéu
		_fundos[i].position.y = -(camera.global_position.y - 3.0) * 0.9  # longe: sobe bem menos que o mapa
	if b.estado == "morto":
		return
	alvo.x = maxf(alvo.x, _volta + 7.6)
	if Acess.camera_suave or rasc or not is_nan(_cena_x):  # cenas e rascunho sempre deslizam
		camera.global_position = camera.global_position.lerp(alvo, minf(1.0, 5.0 * delta))
	else:  # presa no Chapéu: sem arrasto nenhum
		camera.global_position = alvo
	sm.set_shader_parameter("horizonte", 1.6 + (camera.global_position.y - 3.0) * 0.1)  # o horizonte quase não se mexe
	if _tremor > 0.0:  # pisão do coco de roda
		_tremor -= delta
		if Acess.tremor:
			camera.global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _tremor * 0.4


## Sertão: cada pisão forte (pouso) faz o chão seco do cânion tremer, como na pisada do coco.
func pisao() -> void:
	if Tema.MUNDOS[Tema.mundo(borracha.global_position.x)][1] == "mundo_sertao":
		_tremor = 0.3
		Musica.sfx("pouso", 0.0)


func pode_desenhar() -> bool:
	return em_jogo and not fim and borracha.estado != "morto" and not get_tree().paused and not loja.aberta


## Primeira vez que um bicho aparece perto: cartão com o nome dele e o jeito de lidar.
var _apresentados := {}


var _apresentando := false


## 1ª vez que um bicho aparece: tudo para, a câmera chega perto dele, o nome aparece em cima e depois volta.
func _apresentar_bichos(x: float) -> void:
	if hud.centro != "" or _apresentando or not is_nan(_cena_x):
		return
	for r in get_tree().get_nodes_in_group("rabisco"):
		var t: String = r.tipo
		if r.vivo and not t.ends_with("_rei") and not _apresentados.has(t) and Tema.TEXTOS.has("bicho_" + t) 				and absf(r.global_position.x - x) < 7.5:
			_apresentados[t] = true
			if get_tree().current_scene == self:  # nos testes não para nada
				_zoom_bicho(r, t)
			return


## Câmera chega na lojinha, a Mestra explica o que tem lá e como entra; depois o jogador entra quando quiser.
func _chamar_loja() -> void:
	var b := borracha
	b.controlavel = false
	b.velocity = Vector3.ZERO
	var c: Vector3 = CASAS[0]
	_cena_x = c.x
	_cena_y = c.y + 1.8
	_cena_tam = 4.8
	hud.rotulo = Tema.TEXTOS.casa_nome
	hud.rotulo_lado = true  # do lado da porta, longe do balão da Mestra
	hud.rotulo_pos = c + Vector3(1.6, 0.9, 0)
	hud.dica_temporaria("loja_chamado", "", 4.5)
	await _cena_espera(4.0)
	hud.rotulo = ""
	hud.rotulo_lado = false
	hud.dica_temporaria("loja_como_entrar", "cima", 4.5)
	await _cena_espera(3.0)
	_cena_x = NAN
	_cena_y = 3.6
	_cena_tam = 8.5
	if is_instance_valid(b) and b.estado != "morto":
		b.controlavel = true


func _zoom_bicho(r: Node3D, t: String) -> void:
	_apresentando = true
	var volta_pos := camera.global_position
	Engine.time_scale = 0.0  # o mundo congela; só a câmera e o letreiro andam
	var tw := create_tween().set_ignore_time_scale(true).set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(camera, "global_position", Vector3(r.global_position.x, r.global_position.y + 1.1, 20.0), 0.45)
	tw.tween_property(camera, "size", 3.4, 0.45)
	await tw.finished
	hud.rotulo = Tema.TEXTOS["bicho_" + t]
	hud.rotulo_sub = Tema.TEXTOS["bicho_" + t + "_sub"]
	hud.rotulo_pos = r.global_position + Vector3(0, 0.9, 0)
	Musica.sfx("brilho", 0.0)
	await get_tree().create_timer(2.4, true, false, true).timeout
	hud.rotulo = ""
	hud.rotulo_sub = ""
	tw = create_tween().set_ignore_time_scale(true).set_parallel(true).set_trans(Tween.TRANS_SINE)
	tw.tween_property(camera, "global_position", volta_pos, 0.35)
	tw.tween_property(camera, "size", 8.5, 0.35)
	await tw.finished
	Engine.time_scale = 1.0
	_apresentando = false


func _vivos_entre(x0: float, x1: float) -> int:
	var n := 0
	for r in get_tree().get_nodes_in_group("rabisco"):
		if r.vivo and r.global_position.x > x0 and r.global_position.x < x1:
			n += 1
	return n


## Arena de subchefe: fecha a porteira de trás quando entra; abre as duas quando o bicho grande cai.
func _subchefes(x: float) -> void:
	for i in SUBCHEFES.size():
		var sc: Array = SUBCHEFES[i]
		if _sub_estado[i] == 0 and x >= sc[0] + 1.5 and x < sc[1]:
			_sub_estado[i] = 1
			_sub_entrada[i] = _portao(sc[0])
			_apresentar_sub(sc)
			hud.centro = Tema.TEXTOS[sc[2]]
			hud.centro_sub = Tema.TEXTOS[sc[2] + "_sub"]
			get_tree().create_timer(2.5).timeout.connect(func():
				if hud.centro == Tema.TEXTOS[sc[2]]:
					hud.centro = ""
					hud.centro_sub = "")
		elif _sub_estado[i] == 1 and _vivos_entre(sc[0], sc[1]) == 0:
			_sub_estado[i] = 2
			for porta in [_sub_entrada[i], _sub_saida[i]]:
				if is_instance_valid(porta):
					porta.collision_layer = 0
					var tw := create_tween()
					tw.tween_property(porta, "scale", Vector3(1.0, 0.01, 1.0), 0.5)
					tw.tween_callback(porta.queue_free)
			Musica.sfx("poof")
			_coletavel("medalha", Vector3(sc[1] - 3.0, 4.0, 0))
			hud.dica_temporaria("dica_subchefe", "", 4.0)
			_salvar()  # morrer depois daqui não ressuscita o bicho grande


## A câmera vai até o bicho grande, ele dá um pulo com pisão e só então acorda e briga.
func _apresentar_sub(sc: Array) -> void:
	var rei: Rabisco = null
	for r in get_tree().get_nodes_in_group("rabisco"):
		if r.vivo and r.tipo.ends_with("_rei") and r.global_position.x > sc[0] and r.global_position.x < sc[1]:
			rei = r
	if rei == null:
		return
	var b := borracha
	if get_tree().current_scene == self:  # nos testes acorda na hora
		b.controlavel = false
		b.velocity = Vector3.ZERO
		_cena_x = rei.global_position.x
		_cena_y = rei.global_position.y + 1.8
		_cena_tam = 5.5
		await get_tree().create_timer(0.7).timeout
		if is_instance_valid(rei):
			rei.velocity.y = 9.0
		await get_tree().create_timer(0.6).timeout
		_tremor = 0.4
		Musica.sfx("pouso", 0.0)
		Musica.sfx("mugido_curto", 0.0)
		await get_tree().create_timer(0.9).timeout
		_cena_x = NAN
		_cena_tam = 8.5
		_cena_y = 3.6
		if is_instance_valid(b) and b.estado != "morto":
			b.controlavel = true
	if is_instance_valid(rei):
		rei.acordado = true


## Jangada do Velho Chico: vai e volta por cima do rio; o Chapéu anda nela.
func _jangada(x0: float, x1: float) -> void:
	var j := AnimatableBody3D.new()
	j.collision_layer = 1
	j.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.6, 0.3, 1.0)
	cs.shape = bs
	cs.position.y = -0.15
	j.add_child(cs)
	var barco := Personagens.desenho("jangada", 0.0176, Vector2(80, 124), 0.0)  # o casco é o chão da jangada
	barco.position.z = -0.1
	j.add_child(barco)
	var a := Vector3(x0 + 1.4, 2.4, 0)
	var b := Vector3(x1 - 1.4, 2.4, 0)
	j.position = a  # antes de entrar na árvore: o corpo nasce já no lugar
	add_child(j)
	var tw := create_tween().set_loops().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	var tempo := (x1 - x0) / 2.2
	tw.tween_property(j, "position", b, tempo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.6)
	tw.tween_property(j, "position", a, tempo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.6)


func _rabiscos_vivos() -> int:
	var n := 0
	for r in get_tree().get_nodes_in_group("rabisco"):
		if r.vivo and r.global_position.x < X_GRADE:  # só os de antes da porteira contam pra ela abrir
			n += 1
	return n


# ---------------------------------------------------------------- eventos

func perder_vida() -> void:
	if Acess.sem_dano:  # modo ajuda: o empurrão continua, o coração não sai
		return
	vidas -= 1
	if vidas <= 0:
		morrer()


func morrer() -> void:
	if borracha.estado == "morto" or fim:
		return
	caneta.terminar()
	borracha.morrer_anim()
	Musica.tocar(Musica.Estado.MORTE)
	var tw := create_tween()  # a roda de luz fecha no Chapéu, como fim de cena de cordel
	tw.tween_interval(0.7)
	tw.tween_property(hud, "iris", 0.12, 0.6).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.5)
	tw.tween_property(hud, "iris", 0.0, 0.25)
	tw.tween_property(hud, "morte", 1.0, 0.2)
	await get_tree().create_timer(3.6).timeout  # "SE LASCOU!" fica ~1,5 s pra ler
	hud.morte = 0.0
	_reaparecer()
	var abre := create_tween()
	abre.tween_property(hud, "iris", 1.0, 0.6).set_ease(Tween.EASE_OUT)


func voltar_checkpoint() -> void:
	if not em_jogo or fim or borracha.estado == "morto":
		return
	Musica.sfx("clique")
	_reaparecer()


## Volta ao checkpoint: desenhos somem, a fase volta a ser como era nele, tinta e vida enchem.
func _reaparecer() -> void:
	caneta.terminar()
	for t in get_tree().get_nodes_in_group("traco"):
		t.queue_free()
	_restaurar()
	caneta.tinta = caneta.tinta_max
	vidas = 3
	mola = 0.0
	borracha.reviver(CHECKPOINTS[checkpoint_i])
	Musica.tocar(Musica.Estado.EXPLORAR)


func _chamar_apontador() -> void:
	apontador_estado = 1
	_apontador = Apontador.new()
	_apontador.main = self
	add_child(_apontador)
	_apontador.global_position = Vector3(173.5, 2.45, 0)  # dentro da tela, com a fala aparecendo
	Musica.tocar(Musica.Estado.LUTA)
	_apontador.atacar(ALVOS_APONTADOR)


## Guarda o estado da fase (inimigos, estrelinhas, Apontador, grade) pra voltar nele ao morrer.
func _salvar() -> void:
	var rab := []
	for r in get_tree().get_nodes_in_group("rabisco"):
		if r.vivo:
			rab.append([r.global_position, r.tipo])
	var pegas := []
	for c in coletaveis:
		if c.tipo == "estrela" and not c.ativo:
			pegas.append(c)
	_salvo = {"rabiscos": rab, "estrelas": estrelas, "pegas": pegas,
		"apontador": 2 if apontador_estado == 2 else 0, "grade": is_instance_valid(grade)}
	if get_tree().current_scene == self and not _args.has("captura"):  # teste e print não mexem no save
		Save.gravar(self)


## "Continuar" na capa: volta pro último checkpoint com o que já tinha (moedas, compras, colecionáveis,
## subchefes e desafios vencidos). Pula a cena do fuá do Boi.
func _carregar_save() -> void:
	var d := Save.ler()
	if d.is_empty():
		return
	checkpoint_i = clampi(int(d.checkpoint), 0, CHECKPOINTS.size() - 1)
	for i in range(1, checkpoint_i + 1):
		_virar_placa(i)
	borracha.global_position = CHECKPOINTS[checkpoint_i]
	estrelas = int(d.estrelas)
	medalhas = int(d.medalhas)
	for h in d.habilidades:
		habilidades[h] = true
	for i in d.pegos:
		if int(i) < _n_fixos:
			coletaveis[int(i)].pegar()
	for i in mini(d.subchefes.size(), SUBCHEFES.size()):
		if int(d.subchefes[i]) == 2:
			_sub_estado[i] = 2
			_sub_saida[i].queue_free()
			for r in get_tree().get_nodes_in_group("rabisco"):
				if r.global_position.x > SUBCHEFES[i][0] and r.global_position.x < SUBCHEFES[i][1]:
					r.remove_from_group("rabisco")
					r.queue_free()
	for t in d.enigmas:
		enigmas_feitos[t] = true
	for q in find_children("*", "Enigma", false, false):
		q.feito = enigmas_feitos.has(q.tipo)
	for k in d.loja.compradas:
		loja.compradas[int(k)] = true
	loja.vestida = int(d.loja.vestida)
	Personagens.pintar(borracha.m, Loja.ROUPAS[loja.vestida][2])
	for k in d.loja.cordeis:
		loja.cordeis[int(k)] = true
	for k in int(d.loja.carreteis):
		loja.carreteis += 1
		caneta.aumentar_capacidade(capacidade())
	_loja_vista = bool(d.loja_vista)
	for k in range(1, int(d.mundo) + 1):
		_fechar_volta(k)
	if checkpoint_i > 0:
		_args["pular_fua"] = ""


## Desfaz o que aconteceu depois do checkpoint. Habilidades ficam; estrelinhas pegas depois dele
## voltam pro lugar e saem voando do contador do HUD.
func _restaurar() -> void:
	for r in get_tree().get_nodes_in_group("rabisco"):
		r.remove_from_group("rabisco")
		r.queue_free()
	for p in _salvo.rabiscos:
		criar_rabisco(p[0], p[1])
	if is_instance_valid(_apontador):
		_apontador.queue_free()
	_apontador = null
	apontador_estado = _salvo.apontador
	if _salvo.grade and not is_instance_valid(grade):
		_grade()
	for i in _sub_estado.size():  # morreu na arena do subchefe: a porteira de trás abre de novo
		if _sub_estado[i] == 1:
			_sub_estado[i] = 0
			if is_instance_valid(_sub_entrada[i]):
				_sub_entrada[i].queue_free()
	if chefe_estado == 1:  # morreu na batalha: tudo volta pro começo dela
		chefe_estado = 0
		_chefe.queue_free()
		_portao_arena.queue_free()
	var perdidas := 0
	for c in coletaveis:
		if c.tipo == "estrela" and not c.ativo and not c in _salvo.pegas:
			c.voltar()
			perdidas += 1
	estrelas = _salvo.estrelas
	if perdidas > 0:
		hud.perder_estrelas(perdidas)


## Paga na lojinha. O checkpoint também perde as estrelinhas gastas: morrer não devolve o que foi pago.
func gastar_estrelas(n: int) -> void:
	estrelas -= n
	if not _salvo.is_empty():
		# shortcut: se pagou com estrelinha pega depois do checkpoint, ao morrer ela volta pro mapa e o contador fica em 0
		_salvo.estrelas = maxi(0, _salvo.estrelas - n)


func pegar(c: Coletavel) -> void:
	if not c.ativo or borracha.estado == "morto":
		return
	c.pegar()
	match c.tipo:
		"estrela":
			estrelas += 1
			hud.ganhou_estrela()
			Musica.sfx("brilho", 0.1)
			if not _dica_estrela_dada:
				_dica_estrela_dada = true
				hud.dica_temporaria("dica_estrelas", "", 3.5)
		"medalha":
			medalhas += 1
			hud.ganhou_estrela_tinta()
			Musica.sfx("brilho", 0.0)
			borracha.m.rosto.expressar("feliz", 1.5)
			hud.dica_temporaria("dica_medalha", "", 9.0)
		"mola":
			mola = MOLA_DURACAO
			Musica.sfx("checkpoint", 0.0)
			borracha.falar("!", 1.0)
			hud.dica_temporaria("dica_ganhou_mola", "pular", 5.0)
		"coracao":
			vidas = mini(vidas + 1, 3)
			Musica.sfx("refil", 0.0)
			borracha.m.rosto.expressar("feliz", 0.8)
			hud.dica_temporaria("dica_coracao", "", 3.5)
		"tubo":
			caneta.tinta = caneta.tinta_max
			Musica.sfx("refil", 0.0)
			borracha.m.rosto.expressar("feliz", 0.8)
			if not _dica_tubo_dada:
				_dica_tubo_dada = true
				hud.dica_temporaria("dica_tubo", "", 3.0)
		_:
			habilidades[c.tipo] = true
			Musica.sfx("checkpoint", 0.0)
			borracha.falar("!", 1.0)
			hud.dica_temporaria("dica_ganhou_" + c.tipo, "rascunho", 5.0)


## Subiu por cima do mapa: a fita vem, pega a Borracha pela ponta e leva até o chão
## (ou até o checkpoint, se embaixo for buraco). Ninguém morre por isso.
func _pic_pega() -> void:
	_carregando = true
	var b := borracha
	caneta.terminar()
	caneta.automatica = true
	b.controlavel = false
	b.velocity = Vector3.ZERO
	b.set_physics_process(false)
	hud.dica_temporaria("dica_pic_pegou", "", 3.0)
	Musica.sfx("clique", 0.0)
	var de := b.global_position
	var ate := _chao_seguro(de.x)
	var tw := create_tween()
	tw.tween_property(caneta, "cursor", de + Vector3(0, 1.1, 0), 0.35)
	tw.tween_callback(Musica.sfx.bind("refil", 0.0))
	tw.tween_method(_carregar.bind(b), de, ate, 1.3).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(_soltar.bind(b))


func _carregar(p: Vector3, b: Borracha) -> void:
	b.global_position = p
	caneta.cursor = p + Vector3(0, 1.1, 0)


func _soltar(b: Borracha) -> void:
	b.set_physics_process(true)
	b.controlavel = true
	caneta.automatica = false
	_carregando = false


func _chao_seguro(x: float) -> Vector3:
	var tx := clampf(x, PAREDES[0] + 1.0, X_FIM - 1.0)
	var q := PhysicsRayQueryParameters3D.create(Vector3(tx, 11.5, 0), Vector3(tx, -5.0, 0), 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit and hit.position.y < 11.0:
		return hit.position + Vector3(0, 0.05, 0)
	return CHECKPOINTS[checkpoint_i]  # embaixo é buraco


## Quanta tinta cabe na fita com as estrelas de tinta pegas até agora.
func capacidade() -> float:
	return Caneta.TINTA_MAX + TINTA_POR_CARRETEL * loja.carreteis


func _abrir_grade() -> void:
	var g := grade
	grade = null
	g.collision_layer = 0
	Musica.sfx("poof")
	var tw := create_tween()
	tw.tween_property(g, "scale", Vector3(1.0, 0.01, 1.0), 0.5)
	tw.tween_callback(g.queue_free)


## Entrou na arena: a porteira fecha atrás e o Boi desafia o Chapéu.
func _comecar_batalha() -> void:
	chefe_estado = 1
	_portao_arena = _portao(ARENA[0])
	_tremor = 0.4
	Musica.sfx("pouso", 0.0)
	Musica.tocar(Musica.Estado.CHEFE)
	_chefe = Apontador.new()
	_chefe.main = self
	add_child(_chefe)
	_chefe.vencido.connect(_boi_vencido)
	_chefe.global_position = Vector3(ARENA[1] - 1.6, 2.45, 0.3)
	# cena: a câmera chega bem perto do Boi e ele fala antes da briga (qualquer tecla pula a fala)
	var b := borracha
	b.controlavel = false
	b.velocity = Vector3.ZERO
	hud.definir_dica("", "")
	_cena_x = ARENA[1] - 1.9
	_cena_y = 2.7  # o Boi fica no alto da tela; o balão da fala embaixo
	_cena_tam = 3.6
	for k in (["boi_cena_1", "boi_cena_2", "boi_cena_3"] if get_tree().current_scene == self else []):  # nos testes pula a cena
		if not is_instance_valid(_chefe) or chefe_estado != 1:
			break
		_chefe.falar(Tema.TEXTOS[k], 3.2)
		_tremor = 0.25
		await _cena_espera(3.2)
		await get_tree().process_frame  # a mesma tecla não pula duas falas de uma vez
	hud.boi_fala = ""
	_cena_tam = 8.5
	_cena_y = 3.6
	_cena_x = NAN
	if is_instance_valid(b) and b.estado != "morto":
		b.controlavel = true
	if is_instance_valid(_chefe) and chefe_estado == 1:
		_chefe.batalha(ARENA[0], ARENA[1], 2.45)


func _boi_vencido() -> void:
	chefe_estado = 2
	for r in get_tree().get_nodes_in_group("rabisco"):  # os bichos que ele acordou vão embora com ele
		if r.vivo:
			r.apagar()
	_terminar(_chefe)


## Cartão de fase quando entra num mundo novo (FASE 1 Lagoa, FASE 2 Sertão).
func _anunciar_mundo(i: int) -> void:
	var viajou := _mundo_visto >= 0 and i > _mundo_visto
	_mundo_visto = i
	if viajou:
		await _travessia(i)
	Musica.mundo(i)
	hud.centro = Tema.TEXTOS["fase_%d" % (i + 1)]
	hud.centro_sub = Tema.TEXTOS[Tema.MUNDOS[i][1]]
	if i > 0:
		Musica.sfx("checkpoint", 0.0)
	await get_tree().create_timer(3.0).timeout
	if not fim:
		hud.centro = ""
		hud.centro_sub = ""


## Mudou de mundo: a tela escurece com o nome do lugar novo, fecha a porteira de trás (não volta mais),
## o checkpoint passa pra frente e a tela abre já no mundo novo.
func _travessia(i: int) -> void:
	var b := borracha
	b.controlavel = false
	b.velocity.x = 0.0
	hud.viagem = Tema.TEXTOS["viagem_%d" % i]
	var tw := create_tween()
	tw.tween_property(hud, "cortina", 1.0, 0.5)
	await tw.finished
	_fechar_volta(i)
	for k in CHECKPOINTS.size():
		if CHECKPOINTS[k].x > Tema.MUNDOS[i][0] and k > checkpoint_i:
			checkpoint_i = k
			_virar_placa(k)
			break
	b.global_position.x = maxf(b.global_position.x, Tema.MUNDOS[i][0] + 0.8)
	camera.global_position.x = maxf(camera.global_position.x, _volta + 7.6)
	_salvar()
	await get_tree().create_timer(1.8).timeout
	tw = create_tween()
	tw.tween_property(hud, "cortina", 0.0, 0.6)
	hud.viagem = ""
	if b.estado != "morto":
		b.controlavel = true


func _fechar_volta(i: int) -> void:
	var x: float = Tema.MUNDOS[i][0] - 0.5
	if x > _volta:
		_volta = x
		_mandacaru_gigante(x)


## Barreira da volta: um mandacaru gigante (não espeta, só não deixa passar) colado na divisa dos mapas.
func _mandacaru_gigante(px: float) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.position = Vector3(px, 2.4, 0)
	var alta := TETO + 6.0 - 2.4
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.0, alta, 1)  # face da direita na divisa: o Chapéu não chega no mapa de trás
	cs.shape = bs
	cs.position.y = alta / 2.0
	sb.add_child(cs)
	var d := Personagens.desenho("mandacaru", 0.02, Vector2(60, 198), -0.2)
	d.position.x += 0.9  # puxado pra dentro do mapa novo: a câmera não passa da divisa
	d.modulate = Color(0.45, 0.75, 0.42)
	sb.add_child(d)
	var flor := Personagens.desenho("flor_mandacaru", 0.012, Vector2(40, 40), -0.18)  # florzinha no topo
	flor.position += Vector3(0.9, 3.9, 0)
	sb.add_child(flor)
	add_child(sb)
	sb.scale = Vector3(1, 0.05, 1)
	create_tween().tween_property(sb, "scale", Vector3.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _terminar(boi: Apontador = null) -> void:
	fim = true
	caneta.terminar()
	borracha.controlavel = false
	borracha.mover_auto = 0.0
	hud.definir_dica("", "")
	Musica.tocar(Musica.Estado.VITORIA)
	# o Boi bravo volta manso e vira amigo: pede desculpa e brincam juntos no fim da fase
	if boi == null:
		boi = Apontador.new()
		boi.main = self
		add_child(boi)
		boi.global_position = borracha.global_position + Vector3(2.2, 0.0, 0)
	boi.m.rosto.padrao = "feliz"
	boi.m.rosto.expressar("feliz")
	boi.falar(Tema.TEXTOS.boi_amigo, 3.5)
	await get_tree().create_timer(3.6).timeout  # o fim aparece depois da fala (senão cobre ela)
	if get_tree().current_scene != self:  # nos testes a fase termina aqui
		hud.centro = Tema.TEXTOS.fim
		return
	hud.viagem = "E os dois voltaram juntos pro arraial..."
	var tw := create_tween()
	tw.tween_property(hud, "cortina", 1.0, 0.8)
	await get_tree().create_timer(2.6).timeout
	get_tree().change_scene_to_file("res://final.tscn")  # festa, desfile e créditos


# ---------------------------------------------------------------- começo

## O jogo começa direto (a abertura é o vídeo, antes de main.tscn).
func _comecar() -> void:
	Acess.carregar()
	borracha.dir = 1
	borracha.controlavel = true
	em_jogo = true
	_salvar()
	Musica.tocar(Musica.Estado.EXPLORAR)
	_fua_do_boi()


## O fuá (cena antes de jogar): a câmera mostra o arraial em festa; o Boi entra mugindo, atravessa tudo e
## derruba barraca, fogueira e bandeirolas, que ficam no chão. Qualquer botão acelera a cena.
## Em teste/print (--x, --captura sem --cena, ou main dentro de outra cena) pula direto pro arraial destruído.
func _fua_do_boi() -> void:
	var pular: bool = _args.has("x") or _args.has("pular_fua") or (_args.has("captura") and not _args.has("cena")) or get_tree().current_scene != self
	if pular:
		for f in _festa:
			_derrubar(f, 0.01)
		return
	borracha.controlavel = false
	_cena_x = -14.0
	camera.global_position.x = _cena_x
	hud.dica_temporaria("festa_1", "", 3.2)
	await _cena_espera(3.4)
	var boi := Apontador.new()
	boi.main = self
	add_child(boi)
	boi.correr(Vector3(-25.0, 0.05, 0.3), Vector3(20.0, 0.05, 0.3), 5.5)
	Musica.sfx("mugido", 0.0)
	borracha.m.rosto.expressar("susto", 6.0)
	while is_instance_valid(boi):
		_cena_x = clampf(boi.global_position.x, -14.0, 6.0)
		for f in _festa:
			if not f.caiu and boi.global_position.x > f.x - 0.8:
				_derrubar(f, 0.5)
		await get_tree().process_frame
		if Input.is_action_just_pressed("pular") or Input.is_action_just_pressed("atacar") or Input.is_action_just_pressed("ui_accept"):
			Engine.time_scale = 5.0
	Engine.time_scale = 1.0
	_cena_x = NAN
	await _demo_fita()
	borracha.controlavel = true
	hud.dica_temporaria("inicio_fua", "", 5.5)
	await get_tree().create_timer(5.7).timeout
	pass  # as medalhas só são explicadas perto do primeiro desafio (ZONAS_DICA)


## Depois do fuá: a Pastorinha conta que as fitas do chapéu viram chão, e a fita se desenha sozinha
## (um arco na frente do Chapéu); depois volta pro chapéu.
func _demo_fita() -> void:
	var b := borracha
	b.controlavel = false
	b.velocity = Vector3.ZERO
	var o := b.global_position
	# zoom no chapéu: as fitas penduradas nele é que viram chão
	_cena_x = o.x + 1.2  # Chapéu à esquerda, letreiro à direita apontando pras fitas
	_cena_y = o.y + 0.8
	_cena_tam = 3.4
	hud.rotulo = "FITAS DO CHAPÉU"
	hud.rotulo_lado = true
	hud.rotulo_pos = o + Vector3(0.3, 0.35, 0)
	hud.dica_temporaria("historia_fitas", "", 4.5)
	await _cena_espera(3.0)
	hud.rotulo = ""
	hud.rotulo_lado = false
	_cena_x = o.x + 2.0  # abre pra ver a fita esticar
	_cena_y = o.y + 1.6
	_cena_tam = 6.0
	caneta.automatica = true
	caneta.cursor = o + Vector3(0.4, 1.3, 0)
	await get_tree().process_frame
	caneta._comecar()
	for k in 60:
		var u := k / 59.0
		caneta.cursor = o + Vector3(0.4 + u * 3.4, 1.3 + sin(u * PI) * 0.9, 0)
		if caneta.desenhando:
			caneta._continuar()
		await get_tree().process_frame
	caneta.terminar()
	caneta.automatica = false
	hud.dica_temporaria("historia_fitas2", "desenhar", 5.0)
	await _cena_espera(3.2)
	for t in get_tree().get_nodes_in_group("traco"):
		caneta.sugar_traco(t)
	_cena_x = NAN
	_cena_y = 3.6
	_cena_tam = 8.5


func _cena_espera(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()
		if Input.is_action_just_pressed("pular") or Input.is_action_just_pressed("atacar") or Input.is_action_just_pressed("ui_accept"):
			return


## O Boi passou: a coisa da festa cai no chão e fica lá; voa fita e bandeirinha.
func _derrubar(f: Dictionary, dur: float) -> void:
	f.caiu = true
	var n: Sprite3D = f.no
	var tw := create_tween().set_parallel()
	match f.tipo:
		"barraca":  # tomba de lado
			tw.tween_property(n, "rotation:z", -1.35, dur).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "position:y", 0.55, dur)
		"fogueira":  # espalha e apaga
			tw.tween_property(n, "scale", Vector3(1.5, 0.35, 1.0), dur)
			tw.tween_property(n, "modulate", Color(0.45, 0.4, 0.38), dur)
		_:  # varal de bandeirolas desaba e fica emboladinho no chão
			tw.tween_property(n, "position:y", 0.42, dur).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw.tween_property(n, "scale:y", 0.35, dur)
			tw.tween_property(n, "rotation:z", randf_range(-0.12, 0.12), dur)
	if dur < 0.05:
		return
	_tremor = 0.25
	Musica.sfx("poof", 0.0)
	for i in 10:  # fitinhas voam e ficam espalhadas no chão
		var fi := Modelos.caixa(Vector3(0.06, 0.25, 0.01), Tema.FITAS.pick_random())
		add_child(fi)
		fi.global_position = Vector3(f.x, 1.5, 0.25)
		var x: float = f.x + randf_range(-2.5, 3.5)
		var tf := fi.create_tween()
		tf.tween_property(fi, "global_position", Vector3(x, randf_range(2.5, 4.0), 0.25), 0.4).set_ease(Tween.EASE_OUT)
		tf.parallel().tween_property(fi, "rotation:z", randf_range(-6, 6), 0.9)
		tf.tween_property(fi, "global_position:y", 0.04, 0.5).set_ease(Tween.EASE_IN)
		tf.tween_property(fi, "rotation:z", PI / 2.0 + randf_range(-0.3, 0.3), 0.1)


# ---------------------------------------------------------------- testes visuais

## Tira um print da tela e fecha: godot -- --captura=C:/x.png [--x=40] [--espera=2] [--sacar]
## [--tinta=N] [--perto] (close na caneta, sem HUD) [--cabeca [--sugar]] (desenho na cabeça; sugado) [--empurrar] (empurrando uma caixa)
func _capturar(caminho: String, espera: float) -> void:
	if _args.has("tinta"):
		caneta.tinta = float(_args.tinta)
	if _args.has("cabeca") or _args.has("empurrar"):
		await get_tree().create_timer(0.6).timeout
		var p := borracha.global_position
		if _args.has("cabeca"):
			criar_traco(PackedVector3Array([p + Vector3(-0.5, 1.6, 0), p + Vector3(0.5, 1.6, 0)]))
			if _args.has("sugar"):  # print das bolhas de tinta voltando pra fita
				await get_tree().create_timer(1.0).timeout
				caneta.sugar_traco(get_tree().get_nodes_in_group("traco")[-1])
		else:
			criar_traco(PackedVector3Array([p + Vector3(0.7, 0.1, 0), p + Vector3(1.5, 0.1, 0), p + Vector3(1.5, 0.9, 0),
				p + Vector3(0.7, 0.9, 0), p + Vector3(0.7, 0.1, 0)]))
			Input.action_press("direita")
			Input.action_press("empurrar")
	if _args.has("loja") or _args.has("ler"):  # dentro da casinha / lendo cordel
		await get_tree().create_timer(0.5).timeout
		estrelas = 9
		_loja_vista = not _args.has("tutorial")  # print da loja normal, ou do tutorial da 1ª visita
		loja.abrir()
		if _args.has("ler"):
			loja.comprar_cordel(int(_args.get("cordel", "0")))
			loja.pagina = int(_args.ler) if _args.ler != "" else 0
		elif _args.loja != "":
			loja.banca = int(_args.loja)
			loja.na_banca = true
	if _args.has("desafio"):  # prévia da sala do desafio (--errou: com o aviso de erro)
		await get_tree().create_timer(0.5).timeout
		var q: Enigma = find_children("*", "Enigma", false, false)[int(_args.desafio)]
		q.abrir()
		if _args.has("errou"):
			await get_tree().create_timer(4.0).timeout
			q._bateu((q.ritmo[0] + 1) % 3)
	if _args.has("legendas"):  # prévia das legendas de som
		Acess.legendas = true
		Musica.sfx("pulo")
		Musica.sfx("brilho")
		Musica.sfx("mugido")
	if _args.has("andar"):  # anda sozinho pra frente (e volta, com --andar=voltar): testa a travessia
		borracha.mover_auto = 1.0
		if _args.andar == "voltar":
			await get_tree().create_timer(4.5).timeout
			borracha.mover_auto = -1.0
	if _args.has("dalton"):  # prévia do filtro de daltonismo
		Acess.daltonismo = int(_args.dalton)
	if _args.has("morte"):
		await get_tree().create_timer(0.5).timeout
		morrer()
	if _args.has("fitas"):  # fita listrada em curva + fitinhas do Q saindo do laço
		await get_tree().create_timer(0.6).timeout
		var p := borracha.global_position
		var pts := PackedVector3Array()
		for i in 12:
			pts.append(p + Vector3(0.8 + i * 0.25, 1.2 + sin(i * 0.6) * 0.5, 0))
		criar_traco(pts)
		for i in 60:
			caneta._fitinhas(1.0)
			await get_tree().process_frame
	await get_tree().create_timer(espera, true, false, true).timeout  # conta mesmo com o mundo congelado (apresentação dos bichos)
	if _args.has("perto"):
		set_process(false)
		hud.visible = false
		camera.fov = 9.0
		camera.global_position = caneta.global_position + Vector3(0, 0, 20)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(caminho)
	get_tree().quit()
