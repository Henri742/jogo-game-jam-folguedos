extends Node
## Teste rápido dos sistemas principais.
## Rodar: godot --headless --path . res://tests/smoke.tscn   (sai com código 1 se algo falhar)

var falhas := 0


func checar(ok: bool, nome: String) -> void:
	print(("OK    " if ok else "FALHA ") + nome)
	if not ok:
		falhas += 1


func _ready() -> void:
	var X: int = Controles.Tipo.XBOX
	var P: int = Controles.Tipo.PS
	checar(Controles.tipo_por_nome("Xbox Series Controller") == X, "detecta Xbox pelo nome")
	checar(Controles.tipo_por_nome("XInput Gamepad (GLFW)") == X, "detecta XInput")
	checar(Controles.tipo_por_nome("PS5 Controller") == P, "detecta PS5")
	checar(Controles.tipo_por_nome("Wireless Controller") == P, "detecta DualShock 4 no Windows")
	checar(Controles.tipo_por_nome("Qualquer Nome", 0x054C) == P, "detecta Sony pelo fabricante")
	checar(Controles.tipo_por_nome("USB Gamepad") == -1, "genérico fica genérico")
	checar(Icones.alvos("pular", 0) == ["Espaço"] and Icones.alvos("pular", 2) == ["A"], "ícones por ação")

	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await espera(1.0)
	var b: Borracha = main.borracha
	checar(b.is_on_floor(), "borracha cai e fica no chão")
	checar(main.em_jogo and b.controlavel, "o jogo começa direto (a abertura é só o vídeo)")
	checar(main.coletaveis.size() == main.ESTRELAS.size() + main.TUBOS.size() + main.HABILIDADES.size() + main.MOLAS.size(), "coletáveis na fase")
	checar(is_equal_approx(Caneta.TINTA_MAX + Loja.CARRETEIS * main.TINTA_POR_CARRETEL, Caneta.TINTA_TETO), "todos os carretéis enchem a carga inteira da fita")
	checar(main.SEGREDOS.size() + main.SUBCHEFES.size() == Loja.CARRETEIS, "uma medalha (segredo ou subchefe) por carretel")

	var raio := PhysicsRayQueryParameters3D.create(Vector3(main.X_GRADE - 2, main.TETO - 0.5, 0), Vector3(main.X_GRADE + 2, main.TETO - 0.5, 0), 1)
	checar(main.get_world_3d().direct_space_state.intersect_ray(raio).get("collider") == main.grade, "grade do Apontador vai até o teto (escada não passa)")

	# lojinha: compra com estrelinhas, sem dinheiro não leva, roupa comprada fica
	var guardadas: int = main.estrelas
	main.estrelas = 7
	checar(not main.loja.comprar(2) and main.estrelas == 7, "lojinha não vende sem estrelinha suficiente")
	checar(main.loja.comprar(1) and main.estrelas == 2 and main.loja.vestida == 1, "lojinha vende a roupa e cobra")
	checar(main.loja.comprar(0) and main.estrelas == 2 and main.loja.comprar(1) and main.estrelas == 2, "roupa já comprada se veste de graça")
	main.loja.comprar(0)
	main.estrelas = guardadas

	# desenho vira objeto físico e cai no chão
	main.criar_traco(PackedVector3Array([Vector3(8, 2, 0), Vector3(9, 2, 0), Vector3(10, 2.2, 0)]))
	await espera(1.5)
	var tracos := get_tree().get_nodes_in_group("traco")
	checar(tracos.size() == 1, "traço criado")
	checar(tracos.size() == 1 and tracos[0].global_position.y < 0.6 and tracos[0].global_position.y > -0.2, "traço caiu e parou no chão")
	checar(tracos.size() == 1 and absf(tracos[0].global_position.z) < 0.01, "traço não sai do plano")

	# desenho feito em cima dela fica apoiado na cabeça e não empurra ela pra baixo do chão
	var xb := b.global_position.x
	main.criar_traco(PackedVector3Array([Vector3(xb - 0.8, 1.6, 0), Vector3(xb + 0.8, 1.6, 0)]))
	await espera(1.5)
	checar(b.global_position.y > -0.05 and b.is_on_floor(), "desenho em cima da Borracha não afunda ela no chão")
	var sobre: Traco = get_tree().get_nodes_in_group("traco")[-1]
	checar(sobre.global_position.y > b.global_position.y + 0.9 and sobre.global_position.y < b.global_position.y + 1.15, "desenho fica na cabeça dela (%.2f)" % sobre.global_position.y)
	sobre.remove_from_group("traco")
	sobre.queue_free()

	# caixa desenhada no chão: andando contra ela não sai do lugar; segurando "empurrar" ela vai junto
	xb = b.global_position.x
	b.global_position = Vector3(-4.0, 0.05, 0)  # longe das estrelinhas (empurrando, ela andaria até a primeira)
	await espera(0.3)
	main.criar_traco(PackedVector3Array([Vector3(-4.0 + 0.9, 0.1, 0), Vector3(-4.0 + 1.7, 0.1, 0), Vector3(-4.0 + 1.7, 0.9, 0),
		Vector3(-4.0 + 0.9, 0.9, 0), Vector3(-4.0 + 0.9, 0.1, 0)]))
	await espera(1.0)
	var caixa: Traco = get_tree().get_nodes_in_group("traco")[-1]
	var x0 := caixa.global_position.x
	Input.action_press("direita")
	await espera(0.8)
	var parada := caixa.global_position.x - x0
	Input.action_press("empurrar")
	await espera(1.0)
	Input.action_release("empurrar")
	Input.action_release("direita")
	checar(parada < 0.3, "sem segurar, a caixa não é empurrada (%.2f)" % parada)
	checar(caixa.global_position.x - x0 > 1.0, "segurando empurrar, a caixa vai (%.2f)" % (caixa.global_position.x - x0))
	caixa.remove_from_group("traco")
	caixa.queue_free()
	await espera(0.3)
	b.global_position = Vector3(xb, 0.05, 0)
	b.velocity = Vector3.ZERO
	await espera(0.3)

	# andar por cima de uma ponte desenhada não arrasta a ponte (buraco entre x=14 e 16.5)
	main.criar_traco(PackedVector3Array([Vector3(13.4, 0.12, 0), Vector3(15.2, 0.12, 0), Vector3(17.1, 0.12, 0)]))
	await espera(0.6)
	var ponte_b: Traco = get_tree().get_nodes_in_group("traco")[-1]
	var x_ponte := ponte_b.global_position.x
	b.global_position = Vector3(12.3, 0.3, 0)
	b.velocity = Vector3.ZERO
	b.controlavel = false
	b.mover_auto = 1.0
	await espera(1.1)
	var andou_ponte := absf(ponte_b.global_position.x - x_ponte)
	b.mover_auto = -1.0
	await espera(1.2)  # volta inteira por cima da ponte, até o chão do outro lado
	b.mover_auto = 0.0
	b.controlavel = true
	andou_ponte = maxf(andou_ponte, absf(ponte_b.global_position.x - x_ponte))
	checar(b.global_position.x < 13.4 and andou_ponte < 0.25, "andar na ponte não arrasta o desenho (%.2f)" % andou_ponte)
	ponte_b.queue_free()

	# tachinha prende o traço
	main.criar_traco(PackedVector3Array([Vector3(54.5, 2.3, 0), Vector3(55.5, 2.3, 0), Vector3(57.5, 2.3, 0)]))
	await espera(1.5)
	var juntas: Array = main.find_children("*", "HingeJoint3D", false, false)
	checar(juntas.size() == 1, "traço na tachinha ganha junta")
	var preso = get_tree().get_nodes_in_group("traco")[-1]
	checar(preso.global_position.y > 1.0, "traço preso não cai no buraco")

	# beirada: perto da parede (x=24, topo 2.4)
	b.global_position = Vector3(23.6, 1.3, 0)
	b.velocity = Vector3(2, 0, 0)
	b.dir = 1
	await espera(0.2)
	checar(b.estado == "pendurado", "agarra a beirada")
	b._subir()
	await espera(0.7)
	checar(b.estado == "normal" and b.global_position.y > 2.3, "sobe na beirada")

	# golpe com o lápis: rabisco aguenta 3 golpes (sem os rabiscos da fase por perto)
	for r in get_tree().get_nodes_in_group("rabisco"):
		r.queue_free()
	b.global_position = Vector3(70.0, 2.45, 0)
	b.velocity = Vector3.ZERO
	b.dir = 1
	await espera(0.3)
	main.criar_rabisco(Vector3(70.9, 2.45, 0), "calango")
	await espera(0.05)
	var alvo: Rabisco = get_tree().get_nodes_in_group("rabisco")[-1]
	for i in 3:
		b.invul = 5.0
		alvo.global_position.x = b.global_position.x + 0.9
		b.golpe = 0.0
		b._acertados.clear()
		await espera(0.4)
		if i == 0:
			checar(alvo.vivo and alvo.vida == 2, "1 golpe tira 1 de vida (não morre de uma vez)")
	checar(not is_instance_valid(alvo) or not alvo.vivo, "3 golpes apagam o rabisco")

	# a PIC puxa um desenho de volta e recupera a tinta gasta
	main.caneta.tinta = 10.0
	main.criar_traco(PackedVector3Array([Vector3(66, 5, 0), Vector3(67, 5, 0)]))
	await espera(0.05)
	var tr: Traco = get_tree().get_nodes_in_group("traco")[-1]
	main.caneta.sugar_traco(tr)
	await espera(0.6)
	checar(not is_instance_valid(tr) and main.caneta.tinta > 15.0, "PIC puxa o desenho e recupera a tinta (%.1f)" % main.caneta.tinta)
	b.invul = 0.0
	# tinta: desenhar gasta
	var c: Caneta = main.caneta
	c.tinta = 10.0
	c.pontos = PackedVector3Array([Vector3(66, 6, 0)])
	c.desenhando = true
	c.cursor = Vector3(67, 6, 0)
	c._continuar()
	checar(c.tinta < 10.0 and c.tinta > 3.0, "desenhar 1m gasta tinta (%.1f)" % c.tinta)
	c.tinta = 0.5
	c.cursor = Vector3(69, 6, 0)
	c._continuar()
	checar(not c.desenhando, "sem tinta o traço para")

	# rascunho: a PIC passa a limpo e vira ponte por cima do buraco gigante
	c.tinta = c.tinta_max
	main.habilidades["rascunho"] = true
	var pts := PackedVector3Array()
	var x: float = main.VAO[0] - 0.6
	while x <= main.VAO[1] + 0.6:
		pts.append(Vector3(x, 2.6, 0))
		x += 0.5
	c.rascunho = pts
	c.passando = true
	var antes := get_tree().get_nodes_in_group("traco").size()
	await espera(2.0)
	checar(not c.passando and get_tree().get_nodes_in_group("traco").size() == antes + 1, "rascunho vira traço de verdade")
	checar(c.tinta > 30.0 and c.tinta < 50.0, "passar a limpo gasta tinta (%.0f)" % c.tinta)
	await espera(0.5)
	var ponte: Node3D = get_tree().get_nodes_in_group("traco")[-1]
	checar(ponte.global_position.y > 2.0, "a ponte fica apoiada nas bordas do buraco")

	# rosto: expressões trocam a boca, desmaio mostra os olhos em X, a boca mexe falando; virar gira o visual
	var ro: Rosto = b.m.rosto
	ro.expressar("bravo")
	checar(ro.boca_atual() == "brava", "expressão brava troca a boca")
	ro.expressar("desmaio")
	checar(not ro._olhos[0].visible and ro._olhos_x[0].visible, "desmaio mostra os olhos em X")
	ro.expressar("normal")
	var bocas := {}
	ro.falar(0.8)
	for i in 12:
		await espera(0.05)
		bocas[ro.boca_atual()] = true
	checar(bocas.size() >= 2, "a boca mexe enquanto fala (%s)" % ", ".join(bocas.keys()))
	await espera(0.5)
	checar(ro.boca_atual() == "sorriso", "a boca volta pra expressão depois de falar")
	b.dir = -1
	await espera(0.5)
	checar(b.visual.scale.x < -0.9, "virar pra esquerda espelha o boneco de papel")
	checar(m_frente(b) < -0.5, "o rosto fica na frente, olhando pra onde ela vai")
	b.dir = 1
	await espera(0.5)
	checar(m_frente(b) > 0.5, "virar de volta pra direita")
	# o lápis fica nas costas; batendo, vai pra mão; parada um tempo, volta pras costas
	var pe_y := b.global_position.y
	checar(not b.em_mao(), "lápis começa nas costas")
	var ponta: Vector3 = b.m.arma.to_global(Vector3(0, 0.84, 0))
	var cabo: Vector3 = b.m.arma.global_position
	checar(minf(ponta.y, cabo.y) > pe_y + 0.05, "lápis das costas acima do chão (%.2f)" % (minf(ponta.y, cabo.y) - pe_y))
	checar(b.visual.to_local(cabo).x < -0.25, "cabo do lápis atrás do corpo (%.2f)" % b.visual.to_local(cabo).x)
	Input.action_press("atacar")
	await espera(0.05)
	Input.action_release("atacar")
	checar(b.em_mao(), "atacar saca o lápis")
	await espera(0.6)
	ponta = b.m.arma.to_global(Vector3(0, 0.84, 0))
	cabo = b.m.arma.global_position
	checar(minf(ponta.y, cabo.y) > pe_y + 0.05, "lápis na mão acima do chão (%.2f)" % (minf(ponta.y, cabo.y) - pe_y))
	await espera(Borracha.SACADO + Borracha.GUARDAR)
	checar(not b.em_mao(), "sem bater um tempo, guarda o lápis nas costas")

	# estrelinha: encostar pega e conta (é dinheiro, não muda a tinta)
	var estrelas: Array = main.coletaveis.filter(func(k): return k.tipo == "estrela")
	var e0: Coletavel = estrelas[0]
	var antes_e: int = main.estrelas  # pode ter pegado alguma no caminho dos outros testes
	b.global_position = e0.global_position + Vector3(0, -0.5, 0)
	b.velocity = Vector3.ZERO
	await espera(0.15)
	checar(not e0.ativo and main.estrelas == antes_e + 1, "encostar na estrelinha pega ela")
	var livres: Array = estrelas.filter(func(k): return k.ativo)
	while main.estrelas < 5:
		main.pegar(livres.pop_front())
	checar(main.estrelas == 5 and c.tinta_max == Caneta.TINTA_MAX, "estrelinhas não mudam a tinta")
	# quebra-cabeças escondidos dão medalha; medalha compra carretel na casinha
	var qs: Array = main.find_children("*", "Enigma", true, false)
	checar(qs.map(func(e): return e.tipo) == ["zabumba", "candeeiro", "carranca"], "um quebra-cabeça diferente por mapa")
	var zab: Enigma = qs[0]
	zab._bateu((zab.ritmo[0] + 1) % 3)  # errado: volta pro começo do ritmo
	checar(zab.estado[0] == 0 and not zab.feito, "zabumba: batida fora do ritmo recomeça")
	for i in zab.ritmo.duplicate():
		zab._bateu(i)
	var luz: Enigma = qs[1]
	for i in [0, 1, 2]:  # aceso-apagado-aceso-apagado: bater nos 3 primeiros acende tudo
		luz._bateu(i)
	checar(luz.feito, "candeeiros: todos acesos")
	var car: Enigma = qs[2]
	for i in car.estado.size():  # da esquerda pra direita: gira até olhar pro rio
		while car.estado[i] != 0:
			car._bateu(i)
	checar(car.feito, "carrancas: todas olhando pro rio")
	var n0: int = main.coletaveis.size() - 3
	checar(zab.feito and main.coletaveis[n0].tipo == "medalha", "ritmo certo da zabumba solta a medalha")
	for k in 2:  # só a da zabumba fica: o resto do teste conta medalha
		var med: Coletavel = main.coletaveis.pop_back()
		med.queue_free()
	checar(not main.loja.comprar_carretel(), "sem medalha não leva carretel")
	main.pegar(main.coletaveis[-1])
	checar(main.medalhas == 1, "pega a medalha")
	checar(main.loja.comprar_carretel() and main.medalhas == 0, "medalha vira carretel")
	await espera(0.8)
	checar(c.tinta_max == Caneta.TINTA_MAX + main.TINTA_POR_CARRETEL and c.tinta == c.tinta_max, "carretel: cabe mais e enche (%.0f)" % c.tinta_max)
	main.estrelas = 14
	checar(not main.poder(0) and main.loja.comprar_cordel(0) and main.estrelas == 2 and main.loja._estrofes.size() == 31, "cordel se compra e abre pra ler")
	checar(main.poder(0), "cordel lido dá o poder dele")
	main.loja.cordeis.erase(0)  # o resto do teste conta com o golpe normal
	var textos := 0
	for cd in Loja.CORDEIS:
		if FileAccess.file_exists("res://cordeis/%s.txt" % cd[4]):
			textos += 1
	checar(textos == Loja.CORDEIS.size(), "todos os cordéis da banca têm o texto")
	main.loja.lendo = -1
	# tubinho de tinta enche a PIC e volta depois
	var tubo: Coletavel = main.coletaveis.filter(func(k): return k.tipo == "tubo")[0]
	c.tinta = 3.0
	main.pegar(tubo)
	checar(c.tinta == c.tinta_max and not tubo.ativo, "tubinho enche a PIC")
	tubo.voltar()
	checar(tubo.ativo, "tubinho volta")
	# desenho que cai no buraco devolve a tinta
	c.tinta = 10.0
	main.criar_traco(PackedVector3Array([Vector3(40, -9, 0), Vector3(41, -9, 0)]))
	var caiu: Traco = get_tree().get_nodes_in_group("traco")[-1]
	await espera(0.6)  # a PIC puxa de volta (0,35 s)
	checar(not is_instance_valid(caiu) and c.tinta > 15.0, "desenho que cai devolve a tinta (%.1f)" % c.tinta)
	# mola: pulo duplo no ar (só com a habilidade)
	b.global_position = Vector3(66, 6, 0)
	b.velocity = Vector3(0, -2, 0)
	await espera(0.3)  # passa o tempo de "coyote" (pulo logo depois de sair do chão)
	Input.action_press("pular")
	await espera(0.05)
	Input.action_release("pular")
	checar(not b.pulo_ar and b.velocity.y < 0.0, "sem a mola não pula no ar")
	main.mola = 5.0
	b.global_position = Vector3(66, 6, 0)  # de volta pro alto: sem isso, com a máquina lenta ela já pousou
	b.velocity = Vector3(0, -2, 0)
	await espera(0.15)  # passa o coyote, caso ela tenha pousado
	Input.action_press("pular")
	await espera(0.05)
	Input.action_release("pular")
	checar(b.pulo_ar and b.velocity.y > 3.0, "com a mola pula de novo no ar (%.1f)" % b.velocity.y)
	main.mola = 0.05
	await espera(1.2)
	checar(main.mola <= 0.0, "a mola acaba")
	var mola_c: Coletavel = main.coletaveis.filter(func(k): return k.tipo == "mola")[0]
	main.pegar(mola_c)
	checar(main.mola > 0.0 and not mola_c.ativo, "pegar a mola de novo dá mais pulo duplo")
	mola_c.voltar()

	# subir por cima do mapa: a PIC pega e põe no chão (não morre)
	b.global_position = Vector3(5, 16, 0)
	await espera(0.1)
	checar(not b.controlavel and main._carregando, "subiu demais: a PIC pega a Borracha")
	await espera(2.0)
	checar(b.controlavel and b.global_position.y < 1.0 and absf(b.global_position.x - 5.0) < 0.5,
		"a PIC põe ela no chão (%.1f, %.1f)" % [b.global_position.x, b.global_position.y])

	# morte e checkpoint: a fase volta como estava no checkpoint
	main.criar_rabisco(Vector3(66, 2.45, 0))
	await espera(0.05)
	main._salvar()
	var salvas: int = main.estrelas
	for r in get_tree().get_nodes_in_group("rabisco"):
		r.apagar()
	var depois: Array = [livres.pop_front(), livres.pop_front()]
	main.pegar(depois[0])
	main.pegar(depois[1])
	checar(main.estrelas == salvas + 2, "pegou mais 2 depois do checkpoint")
	main.morrer()
	await espera(3.7)
	checar(main.hud._voando.size() == 2, "as 2 estrelinhas perdidas saem voando do contador do HUD")
	await espera(0.3)
	checar(b.estado == "normal" and main.vidas == 3 and c.tinta == c.tinta_max, "morre e volta ao checkpoint cheio")
	checar(b.m.rosto.expressao == "normal", "volta com a cara normal")
	checar(main._rabiscos_vivos() == 1, "inimigo apagado depois do checkpoint volta")
	checar(main.estrelas == salvas and depois[0].ativo and depois[1].ativo, "estrelinhas pegas depois do checkpoint voltam pro lugar")
	checar(main.habilidades.has("rascunho") and main.mola == 0.0, "rascunho continua depois de morrer; a mola não")

	# subchefe da Lagoa: a porteira de trás fecha, o Siri-Rei cai, as duas abrem e sai uma medalha
	b.invul = 999.0
	b.velocity = Vector3.ZERO
	main.criar_rabisco(Vector3(139, 2.45, 0), "siri_rei")  # os testes de antes já tiraram os bichos da fase
	b.global_position = Vector3(main.SUBCHEFES[0][0] + 2.5, 2.6, 0)
	await espera(0.5)
	checar(main._sub_estado[0] == 1 and is_instance_valid(main._sub_entrada[0]), "entrar na arena do subchefe fecha a porteira")
	var medalhas_antes: int = main.medalhas
	for r in get_tree().get_nodes_in_group("rabisco"):
		if r.tipo == "siri_rei":
			r.apagar()
	await espera(0.7)
	checar(main._sub_estado[0] == 2 and not is_instance_valid(main._sub_saida[0]), "Siri-Rei vencido abre a porteira da saída")
	var med := false
	for cm in main.coletaveis:
		if cm.tipo == "medalha" and cm.ativo:
			main.pegar(cm)
			med = true
	checar(med and main.medalhas == medalhas_antes + 1, "subchefe deixa uma medalha")

	# batalha final com o Boi
	b.invul = 999.0
	b.velocity = Vector3.ZERO
	b.global_position = Vector3(main.ARENA[0] + 3.0, 2.6, 0)
	await espera(1.0)
	checar(main.chefe_estado == 1 and is_instance_valid(main._portao_arena), "entrar na arena fecha a porteira e começa a batalha")
	var boi: Apontador = main._chefe
	boi.levar_golpe(1, 1.0)
	checar(boi.vida == 8, "Boi correndo não sente o bastão")
	var t := 0.0
	while not boi.vivo and t < 12.0:
		await espera(0.1)
		t += 0.1
	checar(boi.vivo, "Boi tromba na porteira e fica tonto")
	checar(absf(boi.global_position.y - 2.45) < 0.3, "Boi corre no chão (não voa)")
	while boi.vida > 0:
		boi.vivo = true
		boi._tonto = 1.0
		boi.levar_golpe(1, 1.0)
	await espera(0.6)
	checar(main.chefe_estado == 2 and main.fim, "8 golpes amansam o Boi e o sonho termina")

	print("falhas: %d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Para onde (x no mundo) o rosto da Borracha aponta.
func m_frente(b: Borracha) -> float:
	var r: Node3D = b.m.corpo.find_child("rosto", true, false)
	return r.global_basis.x.x
