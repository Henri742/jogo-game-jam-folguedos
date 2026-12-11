class_name Tema
## Tema: folguedos alagoanos numa noite de festa, em xilogravura de cordel. Cores e textos ficam aqui.

const PAPEL := Color(0.96, 0.9, 0.75)
const TINTA := Color(0.08, 0.22, 0.85)
const GRAFITE := Color(0.33, 0.33, 0.37)
const VERMELHO := Color(1.0, 0.13, 0.2)
const AZUL := Color(0.08, 0.38, 1.0)
const BLOCO := Color(0.13, 0.11, 0.1)    # chão entalhado: massa preta da xilogravura
## Chão de cada mundo: terra escura na cor do lugar (o preto puro chamava atenção demais no mundo colorido).
const CHAO := [Color(0.36, 0.3, 0.22), Color(0.5, 0.27, 0.16), Color(0.3, 0.27, 0.27)]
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

## Quem fala cada legenda da abertura. A cor do nome vem de COR_FALA.
const QUEM_FALA := {
	"abertura_1": "Narrador", "abertura_2": "Narrador", "abertura_3": "Narrador", "abertura_4": "Narrador", "abertura_5": "Mestra", "abertura_6": "Narrador",
}
const COR_FALA := {"Narrador": Color(0.75, 0.85, 1.0), "Mestra": Color(1.0, 0.55, 0.55)}

## Legenda de cada som (Acess.legendas); som sem entrada aqui não ganha legenda (clique de menu, risco da fita).
const LEGENDAS := {
	"pulo": "♪ pulo", "pouso": "♪ tum (pisão)", "golpe": "♪ vush (bastão)", "acerto": "♪ pá! (acertou)",
	"dano": "♪ ai! (perdeu coração)", "poof": "♪ puf!", "checkpoint": "♪ tlim!", "brilho": "♪ brilho (pegou espelhinho)",
	"refil": "♪ fita enchendo", "sem_tinta": "♪ acabou a fita!", "crac": "♪ CRAC!",
	"mugido": "♪ MUUU (o Boi)", "mugido_curto": "♪ mu! (o Boi)", "zabumba": "♪ tum-tum (zabumba)",
	"musica_luta": "♫ música de briga", "musica_chefe": "♫ música tensa: o Boi!", "musica_explorar": "♫ baião",
	"musica_morte": "♫ música triste", "musica_vitoria": "♫ música de festa",
}

const TEXTOS := {
	"dica_andar": "Oxe, Chapéu! Bora atrás do Boi, anda!",
	"casa_nome": "LOJINHA DA MESTRA",
	"loja_chamado": "Ô Chapéu! Essa casinha é a lojinha da Mestra. Os espelhinhos que tu junta viram roupa, cordel e carretel lá dentro!",
	"loja_como_entrar": "Pra entrar, para na frente da porta e aperta pra cima.",
	"loja_tut_1": "Seja bem-vindo, Chapéu! Aqui é o salão: cada prateleira é uma banca. Tem ROUPAS, CORDÉIS e CARRETEL.",
	"loja_tut_2": "Anda pros lados pra escolher a banca e confirma pra chegar perto dela.",
	"loja_tut_3": "Na banca, escolhe o item e confirma pra trocar pelos teus espelhinhos. Roupa comprada tu veste quando quiser.",
	"loja_tut_4": "Cordel comprado tu lê aqui mesmo, e cada um te ensina um PODER! Carretel deixa a fita mais comprida.",
	"loja_tut_5": "Pra sair é só apertar voltar. Lá fora fica tudo parado te esperando. Bora?",
	"casa_placa": "LOJINHA",
	"cordel_poder": "Leu, aprendeu! Ganhou o poder: %s!",
	"casa_entrar": "     entrar",
	"cordel_falta": "Esse ainda não chegou da feira, visse? Volta depois!",
	"carretel_desc": "Carretel de fita: cabe mais fita no chapéu",
	"carretel_sem_medalha": "Carretel é só por medalha! Dizem que tem umas escondidas lá no alto...",
	"carretel_comprou": "Eita, que carretel bonito! Agora cabe mais fita!",
	"carretel_acabou": "Acabou o carretel da banca, meu filho!",
	"enigma_zabumba": "Escuta a zabumba e repete o ritmo!",
	"enigma_candeeiro": "Acende todos os candeeiros de São João!",
	"enigma_carranca": "Vira as carrancas pro rio!",
	"dica_medalhas_inicio": "Fitinha pendurada lá em cima? Tem DESAFIO escondido! Estica uma escada de fita e sobe.",
	"dica_medalha": "MEDALHA DE OURO! É rara: só sai dos desafios escondidos e dos bichos grandes. Na lojinha da Mestra, cada medalha vira um carretel: cabe mais fita no chapéu!",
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
	"dica_estrelas": "Espelhinho do chapéu! Guarda pra lojinha da Mestra, visse?",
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
	"morte_titulo": "SE LASCOU!",
	"morte": "Ai, caiu o chapéu... bora de novo!",
	"boi_amigo": "Muuu... desculpa o fuá! Foi o susto que me fez correr. Bora pra festa?",
	"mundo_lagoa": "LAGOA MUNDAÚ",
	"mundo_sertao": "CÂNION DO SÃO FRANCISCO",
	"festa_1": "Dia de festa no arraial da Lagoa! Tem pastoril, guerreiro, fogueira e bandeirola... ô, beleza!",
	"viagem_1": "E o Chapéu seguiu o Boi pro Sertão...",
	"viagem_2": "...e desceu o Velho Chico atrás dele!",
	"historia_fitas": "Chapéu, as fitas do teu chapéu de Guerreiro são encantadas: onde a fita passa, vira chão! Óia só...",
	"historia_fitas2": "Viu? Estica a fita e passa por cima! Depois puxa ela de volta pro chapéu.",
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
	"dica_coracao": "Um coração! Às vezes o bicho apagado deixa um pra trás.",
	# apresentação de cada bicho na primeira vez que ele aparece
	"bicho_siri": "SIRI DA LAGOA", "bicho_siri_sub": "Anda de lado. Duas bastonadas e ele vira tinta.",
	"bicho_siri_duro": "SIRI CASCUDO", "bicho_siri_duro_sub": "Casco duro: precisa bater mais vezes.",
	"bicho_calango": "CALANGO", "bicho_calango_sub": "Corre ligeiro e dá pulinhos. Espera ele chegar.",
	"bicho_calango_vermelho": "CALANGO VERMELHO", "bicho_calango_vermelho_sub": "Pula alto e te persegue de longe!",
	"bicho_mandacaru": "MANDACARU BRABO", "bicho_mandacaru_sub": "Não anda, mas espeta: pula por cima ou bate.",
	"bicho_mandacaru_florido": "MANDACARU FLORIDO", "bicho_mandacaru_florido_sub": "Mais grande e mais brabo que o outro.",
	"bicho_siri_rei": "SIRI-REI", "bicho_siri_rei_sub": "O rei da Lagoa: grandão, pula e pisa forte!",
	"bicho_calango_rei": "CALANGO-REI", "bicho_calango_rei_sub": "Dono do Sertão: corre e pula de longe!",
	"bicho_boi": "BOI DO REISADO", "bicho_boi_sub": "O dono da festa! Desvia e bate quando ele cansar.",
	"bicho_morcego": "MORCEGO DO VELHO CHICO", "bicho_morcego_sub": "Voa em onda. Bate quando ele descer.",
	# abertura (vídeo do Blender)
	"abertura_1": "Dia de São João no arraial da Lagoa: bandeirola no varal, zabumba tocando...",
	"abertura_2": "...e o Boi dançava no terreiro, com o chapéu de Guerreiro na cabeça.",
	"abertura_3": "Até que uma faísca da fogueira acendeu um foguete, sem ninguém querer!",
	"abertura_4": "E o chapéu, caído no chão... ganhou vida!",
	"abertura_5": "Oxente! Chapéu, tu tá vivo?! Corre atrás do teu amigo Boi e traz ele de volta pra festa!",
	"abertura_6": "E lá se foi o Chapéu atrás do Boi.",
	"generico": "Controle genérico detectado.\nMostrar os botões de qual jeito?",
}
