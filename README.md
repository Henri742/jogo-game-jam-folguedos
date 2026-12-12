[LEIAME.md](https://github.com/user-attachments/files/36249366/LEIAME.md)
# O Fuá do Boi

Tema: **folguedos alagoanos**. Noite de São João no arraial da Lagoa: um foguete estoura, o **Boi do Reisado**
se espanta e foge fazendo um fuá danado. O **Chapéu de Guerreiro** (com o bastão de estrela) pega o beco atrás dele
por três mundos — **Lagoa Mundaú** (coqueiros, palafitas, jangadas), **Sertão / Cânion do São Francisco** (paredões,
sol de cordel) e **Velho Chico, em Penedo** (rio com jangadas que andam, morcegos). Cada mundo tem música própria e
um **subchefe** (Siri-Rei, Calango-Rei) que tranca a arena e solta uma medalha. No fim o Boi se acalma e vira amigo. Estilo xilogravura de cordel; personagens 2D chapados (`arte/2d/*.svg`). Godot 4.7.

- Não existe mais caneta: o Chapéu estica **fitas coloridas** (uma cor por fita, `Tema.FITAS`). A ponta da fita é
  um laço que voa (segue o mouse). A barra listrada no HUD é quanta fita ainda tem no chapéu.
- **Abertura**: antes de jogar, a câmera mostra o arraial em festa (barracas, fogueira, bandeirolas) e o Boi atravessa
  derrubando tudo; os destroços ficam no chão. Qualquer botão acelera a cena.
- **Poder de cordel** (`Loja.PODERES`, aplicado por `main.poder(i)`; cordéis custam 12/16/20/26 pra não sair logo no
  começo): Lampião no Inferno → Brasa de Lampião (bastão alcança mais; dano normal); Debate com São Pedro → Chave de
  São Pedro (segurando o pulo, o chapéu cai devagar); Cachorro com o Gato → Pulo do Gato (pulo 10% mais alto);
  Velha Feiticeira → Mandinga (fita gasta 30% menos). Na 1ª passada pela porta a Mestra chama o Chapéu pra dentro.
- **Fitas na história**: depois do fuá a Mestra conta que as fitas do chapéu de Guerreiro viram chão, e uma fita se
  desenha sozinha na frente do Chapéu e volta pro chapéu (`main._demo_fita`).
- Morte: "SE LASCOU!" no meio da tela em fonte **Xilosa** (Atila Milanio, dafont, `arte/fontes/xilosa.ttf`).
  **Licença: grátis só pra uso pessoal** — antes de vender/publicar, peça licença ao autor ou troque a fonte.
- Fundo em camadas: o horizonte e o fundo de longe ficam presos ao mundo (não sobem quando o Chapéu pula), o de
  longe é desbotado; o cenário de perto pousa no chão de verdade (`_assentar_cenario`).
- Subchefes dormem até o Chapéu entrar na arena; aí a câmera mostra o bicho, ele dá um pisão e acorda.
- **Lojinha da Mestra** (placa "LOJINHA") (uma no meio da Lagoa, outra no Sertão; ↑ na porta): dentro é um salão com
  três prateleiras (cabideiro de chapéus, cordão de cordéis, estante de carretéis); escolhida a prateleira abre o painel
  de compra. Nas roupas, um espelho mostra o Chapéu de verdade vestindo a roupa escolhida (SubViewport em `loja.gd`).
  Roupas e cordéis com espelhinhos; carretel de fita com 1 medalha (cabe +50 de fita).
  Os cordéis comprados abrem num leitor com capa e páginas (`cordeis/`, fontes e domínio público em `cordeis/FONTES.md`).
- **Medalhas** são raras (a Mestra avisa logo no começo): saem dos subchefes e de lugares secretos lá no alto (umas fitinhas penduradas entregam). Em cada
  um há uma casinha **DESAFIO**: chegando nela abre a sala do desafio em tela cheia (`scripts/enigma.gd`), com as peças
  grandes e separadas e um cursor que escolhe uma de cada vez (nada de bater em duas). **Zabumba do coco** na Lagoa
  (ritmo novo sorteado a cada vez; errou = "ERROU!" grande, tela treme e a zabumba toca de novo), **candeeiros de São João** no Sertão (bater vira o candeeiro e os vizinhos; acender todos)
  e **carrancas** no Velho Chico (bater gira ela e a da direita; todas olhando pro rio).
- As Pastorinhas ficam paradas no mapa (Mestra no arraial, Contramestra perto da casinha). As dicas só aparecem no
  começo, cada uma uma vez.
- Perder: o Chapéu pula de susto, rodopia, espalha fitinha e fica com estrelinhas na cabeça; a tela fecha num círculo nele.
- **Capa** (`titulo.tscn`, música própria `musica_titulo`): o Chapéu e o Boi dançando e um menu em folha de cordel
  (`MenuCordel`): Continuar, Novo jogo, Carregar jogo (3 espaços), Configurações, Sair. Jogo novo passa antes pela
  tela de **acessibilidade**, depois a **abertura 3D** (`abertura.tscn`, pulável) e o jogo.
- **Save** (`scripts/save.gd`, `user://save_N.json`), gravado a cada checkpoint: checkpoint, moedas, habilidades,
  compras, colecionáveis pegos, subchefes e desafios vencidos, mundo. Continuar volta no último checkpoint.
- **Fase 1** Lagoa, **Fase 2** Sertão e **Fase 3** Velho Chico: ao cruzar a divisa a tela escurece ("E o Chapéu seguiu
  o Boi pro Sertão..."), fecha uma porteira atrás (não tem volta, a câmera não mostra o mundo de trás) e o cartão da
  fase aparece em letra de cordel (`main._travessia`).
- **Final** (`final.tscn`): o Boi pede desculpa no arraial, o povo levanta a festa, passa o desfile do folguedo com
  confete, a câmera se afasta ("FIM") e sobem os créditos; do lado, o Chapéu e o Boi brincam de pega-pega entrando
  por uma porta do casarão e saindo por outra.
- **Batalha final** (arena no fim do Velho Chico, `Apontador.batalha`): antes, a câmera dá zoom no Boi e ele fala
  num balão grande; a música vira a da luta (`musica_chefe`, tensa). Depois a porteira fecha, o Boi bate a pata três vezes e
  investe; tromba na porteira e fica tonto — é a hora do bastão. 8 golpes amansam o Boi. A cada duas investidas ele
  acorda um calango; com metade da vida corre mais. O Boi muge quando fala (`sfx_mugido`).
- **Acessibilidade** (capa e pausa, itens em `scripts/config.gd`): tamanho da letra, brilho (com um sol quase preto
  de referência: certo é quando ele aparece só de leve), **legendas de som** (4 s cada: `Tema.LEGENDAS`, sinal
  `Musica.tocou`), **daltonismo** (protanopia, deuteranopia, tritanopia), tela tremendo, modo ajuda (sem perder coração),
  dicas mais longas e ícones do controle genérico. Brilho e daltonismo são o autoload `Tela` (`scripts/tela.gd`), por
  cima de tudo. Salvo em `user://acessibilidade.cfg` (`scripts/acess.gd`). Os botões que aparecem na tela são os do
  aparelho em uso (`Cordel.botao`).
- Chão: terra escura na cor de cada mundo (`Tema.CHAO`), não mais preto puro. O sol fica parado no céu.
- A fita é de uma cor só (muda a cada fita), uma tira lisa só com brilho de cetim (`Modelos.mat_fita`, `Modelos.fita_lisa`). Na fita encantada (Q) saem
  fitinhas coloridas balançando do laço.
- **Guias**: as Pastorinhas — a Mestra (cordão encarnado) e a Contramestra (azul, nas fofocas) — andam no chão atrás
  do Chapéu e o balão aponta pra quem fala. Explicam o jogo com gíria alagoana (oxe, vixe, arretado, avexado, fuá, arengueiro, pegar o beco, leseira, massa, visse...).
- **Inimigos** (`scripts/rabisco.gd`, tabela `TIPOS`): Siri Arengueiro (Lagoa; anda de lado), Siri Casco-Duro
  (variação: 4 golpes), Calango Arretado (Sertão; dá pulinhos), Calango Vermelho (variação: pula alto e corre
  atrás), Mandacaru Espinhento (parado, cospe espinho) e Mandacaru Florido (variação: leque de 3 espinhos), Morcego (Velho Chico; voa e dá rasante). O Boi
  acorda os mais fortes com cabeçadas no chão.
- Música (`tools/gen_audio.gd`): baião/coco com zabumba, triângulo, ganzá, palmas e pífano; na luta, chocalho e
  zabumba dobrada. Prévias em `docs/previa/`.
- Nomes internos antigos continuam no código (`Borracha` = Chapéu, `Apontador` = Boi, `Rabisco` = bicho,
  `Caneta` = fita, `tinta` = fita no chapéu, tipo `"estrela"` = espelhinho, `"estrela_tinta"` = carretel,
  `"tubo"` = novelo, `"rascunho"` = fita encantada) pra não quebrar o resto; só o visual e os textos mudaram.

## Abrir (qualquer PC com Windows)
1. Baixe o projeto (GitHub → Code → Download ZIP, ou `git clone`) e extraia.
2. Tenha o **Godot 4.7** (https://godotengine.org/download/windows/) nesta pasta, em Downloads ou na Área de Trabalho.
3. Dois cliques em **Jogar.bat** (ou **Abrir no editor.bat** pra mexer). Na primeira vez demora um pouco:
   o Godot recria o cache das imagens e sons.

Sem os atalhos: Godot → Importar → escolher `project.godot` → F5.

## Controles
| Ação | Teclado/mouse | Xbox | PS |
|---|---|---|---|
| Andar | A / D | Analógico esq. | Analógico esq. |
| Pular (com a mola: pula de novo no ar) | Espaço | A | ✕ |
| Bater com o bastão (o calango leva 3 golpes) | Botão esquerdo | X | □ |
| Esticar fita | Botão direito | RT + analógico dir. | R2 + analógico dir. |
| Fita encantada, depois de pegar o carretel dourado (segura: tempo quase para e a câmera afasta; estica; solta e ela se firma) | Q | LT | L2 |
| Subir na beirada | W / Espaço | Cima / A | Cima / ✕ |
| Recolher uma fita (volta enroladinha pro chapéu, com confete) | E / botão do meio | LB | L1 |
| Empurrar um desenho (caixa, escada...): encoste nele e segure (ela estica os braços e faz força) | Shift | B | ○ |
| Pausa (tem "Voltar ao checkpoint") | Esc | Menu | Options |

## Coisas pra pegar
- **Espelhinhos**: contam no HUD; são a moeda da barraca de roupas.
- **Novelos**: enchem o chapéu de fita e voltam depois de uns segundos.
- **Pé-de-vento**: pulo duplo por um tempo. **Carretel dourado**: libera a fita encantada.
- Fita que cai num buraco volta sozinha pro chapéu.
- Fita feita em cima do Chapéu fica apoiada na cabeça dele (não o afunda no chão).
- Morreu? Volta tudo como estava no checkpoint (bichos, Boi, porteira); os espelhinhos pegos depois dele
  voam pra fora do contador. As habilidades ficam.
- **Carretéis** (8, escondidos): uma trilha de pegadinhas no chão indica onde estão. A cada 2, cabe mais fita
  no chapéu.
- **Lojinha do Bigodudo** (logo depois do checkpoint de x 74): parada na frente de uma roupa, ↑ compra com
  espelhinhos ou veste. Roupa comprada fica pra sempre. As roupas ficam em `scripts/loja.gd` (`ROUPAS`).

## Abertura e legendas
- Legendas da abertura: `Tema.TEXTOS` (`abertura_*`), com dono em `Tema.QUEM_FALA` (Narrador, Mestra).
  Os tempos ficam em `arte/gerar_abertura_festa.py` (`LEGENDAS`, `SONS`), que grava `arte/abertura_tempos.json`.
- Voz gravada (opcional): grave cada fala com o nome da chave (`abertura_1.wav`...), ponha em `audio/voz_bruta/`
  e rode `powershell -ExecutionPolicy Bypass -File tools\limpar_voz.ps1` → `audio/voz/<chave>.ogg`.

## Onde mexer quando o tema sair
- `scripts/tema.gd` — cores e todos os textos/falas.
- `scripts/abertura.gd` — toca o vídeo da abertura (`arte/abertura.ogv`) com legendas e sons nos tempos de
  `arte/abertura_tempos.json`. Pula com Espaço/A/Esc.
- Arte 3D (Blender 5.3, visual toon com contorno). Cada script roda sozinho:
  - `arte/2d/*.svg` — Chapéu de Guerreiro, Boi, rosto, espada, giz, espelhinho e carretel (xilogravura, 2D).
    Montados como bonecos de papel em `scripts/personagens.gd`. Edite no Inkscape; o Godot reimporta.
  - `arte/gerar_abertura_festa.py` — a abertura 3D (~22 s): arraial em diorama de papel (barracas, varais,
    fogueira, coqueiros), o Boi dança, o foguete estoura, ele foge derrubando a barraca. Os personagens são recortes
    PNG feitos pelo próprio jogo: `godot --path . --script res://tools/recortes.gd` → `arte/abertura_recortes/`.
    Prévia de alguns quadros: `-- --previa C:/pasta`.
  ```
  blender --background --factory-startup --python arte/gerar_abertura_festa.py -- --quadros C:/tmp/quadros
  ffmpeg -y -framerate 24 -i C:/tmp/quadros/%04d.png -vf "fade=out:st=21.4:d=0.6:color=white" -c:v libtheora -q:v 8 arte/abertura.ogv
  ```
  Renderize os quadros fora do projeto (o Godot importaria os PNGs).
  - Antigos, não usados mais: `arte/gerar_abertura.py` (história do caderno), `gerar_personagens.py`, `preparar_ruthe.py`, `importar_moveis.py`.
- `scripts/main.gd` — layout da fase (`_montar_fase` e as listas no topo: `ESTRELAS`, `TUBOS`, `HABILIDADES`, checkpoints...).
- `scripts/coletavel.gd` — espelhinho, carretel, tubinho, mola e giz de rascunho (modelo e coleta).
- Volume de música e efeitos: menu de pausa (Esc/Start).
- `tools/gen_audio.gd` — músicas e efeitos. Depois de mudar, rode:
  `godot --headless --path . --script res://tools/gen_audio.gd` e `godot --headless --path . --import`

## Testes
`godot --headless --path . res://tests/smoke.tscn` (sai com erro se algo quebrar)

Print da tela: `godot --path . -- --captura=C:/print.png --x=40 --espera=2`
(`--cabeca`, `--cabeca --sugar` e `--empurrar` mostram o desenho na cabeça, as bolhas de tinta e ela empurrando;
com `--abertura`, o print é da abertura: `godot --path . -- --abertura --captura=C:/print.png --espera=12`)

## Executável, capa e ícone
- Gerar o .exe: templates do Godot 4.7.2 instalados; `Godot --headless --path . --export-release "Windows Desktop" "build/O Fua do Boi.exe"` (um arquivo só, roda em qualquer Windows 64 bits; build/ fica fora do git).
- Ícone: icon.png / icon.ico (o Chapéu), também dentro do .exe. Capa de apresentação: arte/apresentacao/capa.png (1920x1080); ícone grande: arte/apresentacao/icone_1024.png.
- A capa sai da tela de título sem menu (`titulo.tscn -- --titulo --capa --captura=...`) com os recortes grandes por cima.

## Rodada: narração, lojinha com tutorial, mugido de verdade
- **Narração da abertura**: audio/voz/abertura_1..6.ogg (cortadas da gravação do narrador; a Mestra é a "voz mais velha"), volume normalizado; a música abaixa enquanto alguém fala. Tempos em arte/abertura_tempos.json (e no gerador do Blender).
- **Lojinha**: chegando perto, a câmera mostra a casinha, a Mestra explica e ensina a entrar (↑). Na 1ª entrada, 5 falas de tutorial (confirmar passa); não puxa mais o jogador pra dentro.
- **Mugido real** (Lucien Mahin, CC BY-SA 4.0, Wikimedia Commons), nos créditos; os sintéticos ficaram em backups/mugido_sintetico/.
- **Final e créditos**: o Chapéu não afunda mais no chão (a altura do corpo era zerada), pernas e braços no lugar.
- Chapéu original mantido; filtro monocromático descartado.

## Rodada: rolagem nos menus, zoom nos bichos, fogo, postes, nitidez
- **Menus rolam** quando os itens não cabem (setinhas em cima/embaixo); rodapé com faixa de papel e botões em tinta preta.
- **Analógico**: um passo por empurrada nos menus, desafios e loja (Controles.empurrou / passo_eixo).
- **Volume**: a música da capa segue o volume de música.
- **Nitidez**: SVGs importados com mipmaps (antes serrilhavam/borravam ao diminuir).
- **Cursor** próprio de xilogravura (arte/2d/cursor.svg), sempre visível.
- **Batuque** sem o clique da seleção.
- **Pedras** de perto aparecem inteiras no chão e o Chapéu faz sombra nelas ao passar na frente.
- **Mandacaru da divisa** menor, com flor; nome do mapa numa tabuleta de papel.
- **Apresentação dos bichos**: o mundo congela, a câmera chega perto e o nome aparece em cima do bicho.
- **Fitas**: na fala da Mestra a câmera chega no chapéu e um letreiro aponta "FITAS DO CHAPÉU".
- **Brasa de Lampião**: a estrela do bastão pega fogo. **Chave de São Pedro**: planando, braços pra cima e fitinhas caindo.
- **Bandeirolas** com postes de madeira (abertura, capa e final). Chapéu do final com os braços no lugar.
- Créditos: Henrique Leandro Ramos Silva. Título do jogo em tinta preta.
- export_presets.cfg (Windows, .exe com o jogo embutido em build/).

## Rodada: sem prego, controles, loja, música e final mais cheio
- **Prego removido** do jogo todo (paredões voltaram à altura antiga). O primeiro siri saiu do começo: o 1º bicho só aparece depois da placa de bater.
- **Dicas uma por vez**: andar → pular → beirada → desenhar → recolher a fita (no buraco) → bater → desafio/medalhas.
- **Bichos apresentados** com nome e jeito de lidar na 1ª vez que aparecem; **coração** cai de bicho apagado (20%).
- **Controle**: A confirma e B volta em todos os menus (o Godot 4.7 não liga botão nenhum em ui_accept/ui_cancel). Menus, loja e portas desenham o botão de verdade (tecla ou botão do controle) em vez de setas/letras.
- **Andar sem tranco**: interpolação de física ligada e câmera seguindo a posição interpolada; "Câmera com arrasto" desligada prende a câmera no Chapéu.
- **Loja pausa o mundo** (ninguém morde o Chapéu lá dentro); chapéus e carretel da loja usam os mesmos desenhos do jogo; capas de cordel novas em arte/capas/.
- **Fundo**: sem véu branco; jangadas e pedras de longe são recortes opacos com borda de papel branco (scripts/adesivo.gdshader), pequenos no horizonte.
- **Travessia**: o nome do mapa só aparece indo pra frente; a barreira de volta é um mandacaru gigante (não espeta); letreiro do mapa em letra de cordel.
- **Música**: faixas novas geradas em tools/gen_audio.gd: musica_enigma (desafios), musica_batuque (marcação; o ritmo da zabumba cai no tempo dela) e musica_final (festa do final).
- **Final**: bichos da viagem viram amigos e dançam, morcegos voando, mais barracas/coqueiros/bandeirolas.
- **Abertura**: só a copa vermelha fica na cabeça do Boi; ela cai e a parte amarela aparece quando o chapéu ganha vida.
- **Boi**: rabo preso no corpo, chifres inteiros, boca no meio do focinho, pernas atrás da saia. Chapéu voltou aos braços e pernas de antes.

## Rodada: prego, ritmo das dicas, gravura, abertura de dia
- **Prego de verdade** (tábua, haste e cabeça de ferro): 4 pregos (x 56, 106.8, 215.2, 314.8). Os três novos ficam diante de paredões altos que só se sobe com a gangorra da fita.
- **Dicas uma por vez**: o desafio zabumba passou para x 85; medalhas só são explicadas perto dele; a primeira medalha explica o que é e para que serve.
- **Visual**: filtro de traço de xilogravura (pode desligar em Configurações → "Traço de xilogravura"); opção "Câmera com arrasto" para quem enjoa com o movimento.
- **Fundo**: barcos e morros do longe opacos, puxados para a cor do céu, com véu claro; passam mais rápido por trás. Pedras do meio-fundo assentam no chão inteiro.
- **Chapéu**: braços e pernas viraram fitas com guizo, e o chapéu ganhou aba com franja.
- **Abertura (30 s, de dia)**: o Boi dança com o chapéu na cabeça; uma faísca acende o foguete sem querer; a câmera segue o foguete; o Boi se assusta e o chapéu cai; ele foge; o chapéu ganha vida; a Mestra se espanta e fala com ele; o Chapéu sai atrás do Boi, que já sumiu.
