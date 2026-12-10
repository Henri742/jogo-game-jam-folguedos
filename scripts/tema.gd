class_name Tema
## Tema: folguedos alagoanos numa noite de festa, em xilogravura de cordel. Cores e textos ficam aqui.

const PAPEL := Color(0.96, 0.9, 0.75)
const TINTA := Color(0.08, 0.22, 0.85)
const GRAFITE := Color(0.33, 0.33, 0.37)
const VERMELHO := Color(1.0, 0.13, 0.2)
const AZUL := Color(0.08, 0.38, 1.0)
const BLOCO := Color(0.13, 0.11, 0.1)    # chão entalhado: massa preta da xilogravura
const CORTE := Color(0.96, 0.9, 0.75)    # cortes brancos (da goiva) no chão
const CONTORNO := Color(0.08, 0.08, 0.1)
const DOODLE := Color(0.95, 0.5, 0.1)     # guia (laranja de marca-texto)
const FOFOCA := Color(0.9, 0.25, 0.65)    # guia fofoqueiro (rosa)
## Os 3 mapas da fase: [x onde começa, chave do nome, cor do céu, cor de baixo (mar ou pedra)]
const MUNDOS := [
	[-99.0, "mundo_lagoa", Color(0.78, 0.92, 0.96), Color(0.16, 0.62, 0.66)],
	[150.0, "mundo_sertao", Color(0.99, 0.86, 0.55), Color(0.8, 0.45, 0.25)],
	[285.0, "mundo_rio", Color(0.98, 0.7, 0.55), Color(0.2, 0.45, 0.58)],
]


static func mundo(x: float) -> int:
	var i := 0
	for k in MUNDOS.size():
		if x >= MUNDOS[k][0]:
			i = k
	return i


## Fitas coloridas do chapéu de Guerreiro: cada desenho da caneta sai numa delas, em rodízio.
const FITAS: Array[Color] = [Color(0.91, 0.15, 0.17), Color(0.11, 0.44, 0.85), Color(0.97, 0.76, 0.1),
	Color(0.11, 0.6, 0.3), Color(0.93, 0.35, 0.6), Color(0.98, 0.5, 0.1)]
static var _fita := 0


static func proxima_fita() -> Color:
	return FITAS[(_fita + 1) % FITAS.size()]


## Próxima cor de fita (rodízio).
static func fita() -> Color:
	_fita += 1
	return FITAS[_fita % FITAS.size()]

## Quem fala cada legenda da abertura (sem nome = som, como o CRAC). A cor do nome vem de COR_FALA.
const QUEM_FALA := {
	"quarto_1": "Narrador", "quarto_2": "Narrador", "quarto_2b": "Narrador", "quarto_2d": "Narrador",
	"quarto_3": "Narrador", "quarto_5b": "Narrador", "quarto_7": "Narrador",
	"quarto_1a": "Ruthe", "quarto_1b": "Ruthe", "quarto_1e": "Ruthe", "quarto_1c": "Ruthe", "quarto_1d": "Ruthe", "quarto_1f": "Ruthe",
	"quarto_2c": "Ruthe", "quarto_3b": "Borracha", "quarto_6": "Borracha", "quarto_3c": "Apontador", "quarto_5": "Apontador",
}
const COR_FALA := {
	"Narrador": Color(0.75, 0.85, 1.0), "Ruthe": Color(1.0, 0.6, 0.75),
	"Borracha": Color(1.0, 0.45, 0.45), "Apontador": Color(0.75, 0.78, 0.82),
}

const TEXTOS := {
	"dica_andar": "Oxe, Chapéu! Bora atrás do Boi, anda!",
	"casa_nome": "CASINHA DA MESTRA",
	"casa_entrar": "↑ entrar",
	"casa_controles": "←/→ escolher   ↑/↓ trocar de banca   Espaço comprar / vestir / ler   X sair",
	"cordel_controles": "←/→ virar a página   X fechar o folheto",
	"cordel_falta": "Esse ainda não chegou da feira, visse? Volta depois!",
	"carretel_desc": "Carretel de fita: cabe mais fita no chapéu",
	"carretel_sem_medalha": "Carretel é só por medalha! Dizem que tem umas escondidas lá no alto...",
	"carretel_comprou": "Eita, que carretel bonito! Agora cabe mais fita!",
	"carretel_acabou": "Acabou o carretel da banca, meu filho!",
	"cordao_placa": "Arruma o cordão como no estandarte!",
	"dica_medalhas_inicio": "Ói, Chapéu: o Boi espalhou as medalhas de ouro da festa! Quando vir fitinha pendurada lá no alto, estica uma escada de fita e sobe. Os bichos grandes também guardam uma!",
	"dica_medalha": "Uma medalha! Leva na casinha da Mestra que ela troca por um carretel de fita.",
	"loja_ola": "Entra, Chapéu! Tem roupa de folguedo, cordel novinho e carretel de fita!",
	"loja_obrigado": "Ficou arretado de bonito! Volte sempre!",
	"loja_pobre": "Eita... volta com mais espelhinho, meu filho!",
	"loja_comprar": "↑ comprar (%d espelhinhos)",
	"loja_falta": "faltam %d espelhinhos",
	"loja_vestir": "↑ vestir",
	"loja_vestindo": "vestindo",
	"dica_pular": "Pula o buraco, senão cai na lagoa!",
	"dica_beirada": "Pula na parede e se agarra na beirada. Sobe com:",
	"dica_desenhar": "Sem ponte? Estica uma fita do teu chapéu!",
	"dica_tinta": "Fita no lugar errado? Segura que ela volta enroladinha pro chapéu!",
	"dica_tachinha": "Passa a fita pelo prego: ela fica presa e gira!",
	"dica_atacar": "Bicho arengueiro! Dá-lhe com o bastão, sem leseira!",
	"dica_empurrar": "Segura pra empurrar a fita:",
	"dica_sugar": "Acabou a fita? Puxa de volta uma fita velha:",
	"dica_rascunho": "Buraco grande que só! Segura pra ESTICAR a fita encantada!",
	"dica_rascunho2": "Solta e a fita se firma, bem esticadinha!",
	"dica_grade": "Espanta todos os bichos do Boi pra porteira abrir!",
	"dica_pegar_rascunho": "Buraco grande que só... pega a fita encantada ali!",
	"dica_ganhou_rascunho": "Fita encantada! Segura pra esticar por cima do buraco:",
	"dica_ganhou_mola": "Pé-de-vento! Por um tempinho dá pra pular de novo no ar:",
	"dica_mola_acabou": "O pé-de-vento passou! Ele volta daqui a pouco.",
	"dica_pic_pegou": "Vixe, por aí não! A fita te traz de volta.",
	"dica_estrelas": "Espelhinho do chapéu! Guarda pra casinha da Mestra, visse?",
	"dica_estrela_tinta": "Carretel! Pega mais um e cabe mais fita no chapéu.",
	"dica_mais_tinta": "Carretel novo: cabe mais fita no chapéu! Massa demais!",
	"cartaz_tinta": "Carretéis de FITA!",
	"cartaz_tinta_1": "Tem uns escondidos no caminho. Espia bem!",
	"cartaz_tinta_2": "A cada 2, cabe mais fita no chapéu.",
	"dica_tubo": "Novelo de fita: enche teu chapéu! Ele volta daqui a pouco.",
	"dica_tinta_volta": "A fita caiu no buraco, mas voltou pro chapéu!",
	"apontador": "Muuu! Tô avexado que só! Vou acordar tudo que é bicho!",
	"risada": "Muuu-hehehe!",
	"fim": "A festa recomeçou!",
	"fim_sub": "O Boi voltou pro terreiro e o folguedo foi até o sol raiar :)",
	"morte": "Ai, caiu o chapéu!",
	"boi_amigo": "Muuu... desculpa o fuá! Eu só queria brincar. Bora pra festa?",
	"mundo_lagoa": "LAGOA MUNDAÚ",
	"mundo_sertao": "CÂNION DO SÃO FRANCISCO",
	"festa_1": "Noite de festa no arraial da Lagoa! Tem pastoril, guerreiro, fogueira e bandeirola... ô, beleza!",
	"inicio_fua": "Vixe Maria! O Boi se soltou e fez um fuá danado! Pega o beco atrás dele, Chapéu!",
	"boi_cena_1": "Muuu! Então foi tu que veio atrás de mim desde a Lagoa, Chapéu?",
	"boi_cena_2": "Desfiz a festa, espalhei bicho na Lagoa, no Sertão e aqui no Velho Chico... ninguém me segura!",
	"boi_cena_3": "Se quer me levar de volta pro terreiro, vai ter que me amansar. Bora!",
	"boi_desafio": "Muuu! Quer me amansar? Vem, Chapéu, se for arretado!",
	"boi_bravo": "MUUU! Tô ficando aperreado!",
	"dica_boi_tonto": "Ele bateu e ficou tonto! Dá-lhe com o bastão!",
	"fase_1": "FASE 1",
	"fase_2": "FASE 2",
	"fase_3": "FASE 3",
	"mundo_rio": "VELHO CHICO, EM PENEDO",
	"subchefe_lagoa": "SIRI-REI!",
	"subchefe_lagoa_sub": "o dono da Lagoa não deixa ninguém passar",
	"subchefe_sertao": "CALANGO-REI!",
	"subchefe_sertao_sub": "o maior calango do Sertão quer briga",
	"dica_subchefe": "Arretado! Caiu uma medalha: leva pra Mestra trocar por carretel!",
	"pular_intro": "Pular",
	# cena do quarto
	"quarto_1": "Toda noite, a Ruthe desenhava no caderno até cair no sono...",
	"quarto_1a": "Pronto! Agora é só passar a limpo...",
	"quarto_1b": "Ops! Era a caneta, não o lápis!",
	"quarto_1e": "Calma... a borracha resolve!",
	"quarto_1c": "Ih... só espalhou a tinta!",
	"quarto_1d": "Ah... deixa assim mesmo. Amanhã eu arrumo.",
	"quarto_1f": "Aaaah... que sono...",
	"quarto_2": "...e quando ela dormia, a imaginação dela acordava.",
	"quarto_2b": "Naquela noite, as coisas da mesa ganharam vida.",
	"quarto_2c": "Zzz... mais um desenho... zzz...",
	"quarto_2d": "Primeiro acordou a Borracha. Depois... o Apontador.",
	"quarto_3": "Um lápis! Um só, e dois querendo ele.",
	"quarto_3b": "É meu!",
	"quarto_3c": "Não, é MEU!",
	"quarto_4": "CRAC!",
	"quarto_5": "Hehehe! Fiquei com a ponta boa! Vou rabiscar esse caderno inteiro!",
	"quarto_5b": "E lá se foi o Apontador, rabiscando tudo pelo caminho.",
	"quarto_6": "Vem, PIC! Atrás dele!",
	"quarto_7": "E foi assim que começou a aventura da Borracha.",
	"generico": "Controle genérico detectado.\nMostrar os botões de qual jeito?",
}
