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
- **Poder de cordel** (`Loja.PODERES`, aplicado por `main.poder(i)`): Lampião no Inferno → Brasa de Lampião (bastão
  alcança mais e bate dobrado); Debate com São Pedro → Chave de São Pedro (pulo no ar sempre); Cachorro com o Gato →
  Pulo do Gato (pulo mais alto); Velha Feiticeira → Mandinga (fita gasta a metade). Na 1ª passada pela porta a
  Mestra chama o Chapéu pra dentro (loja aberta na banca de cordel).
- Um fio fino de fita liga o topo do chapéu ao laço: a fita sai do chapéu.
- Morte: "SE LASCOU!" no meio da tela em fonte **Xilosa** (Atila Milanio, dafont, `arte/fontes/xilosa.ttf`).
  **Licença: grátis só pra uso pessoal** — antes de vender/publicar, peça licença ao autor ou troque a fonte.
- Fundo em camadas: o horizonte e o fundo de longe ficam presos ao mundo (não sobem quando o Chapéu pula), o de
  longe é desbotado; o cenário de perto pousa no chão de verdade (`_assentar_cenario`).
- Subchefes dormem até o Chapéu entrar na arena; aí a câmera mostra o bicho, ele dá um pisão e acorda.
- **Lojinha da Mestra** (placa "LOJINHA") (uma no meio da Lagoa, outra no Sertão; ↑ na porta): lojinha de roupas e banca de cordel
  (pagas com espelhinhos; cordel é mais barato) e carretel de fita (1 medalha cada, cabe +50 de fita).
  Os cordéis comprados abrem num leitor com capa e páginas (`cordeis/`, fontes e domínio público em `cordeis/FONTES.md`).
- **Medalhas** são raras (a Mestra avisa logo no começo): saem dos subchefes e de lugares secretos lá no alto (umas fitinhas penduradas entregam), , cada um com um
  quebra-cabeça diferente (`scripts/enigma.gd`, tudo no bastão): **zabumba do coco** na Lagoa (escuta o ritmo e repete
  nos tambores numerados), **candeeiros de São João** no Sertão (bater vira o candeeiro e os vizinhos; acender todos)
  e **carrancas** no Velho Chico (bater gira ela e a da direita; todas olhando pro rio).
- As Pastorinhas ficam paradas no mapa (Mestra no arraial, Contramestra perto da casinha). As dicas só aparecem no
  começo, cada uma uma vez.
- Perder: o Chapéu pula de susto, rodopia, espalha fitinha e fica com estrelinhas na cabeça; a tela fecha num círculo nele.
- **Tela de título** (`titulo.tscn`, música própria `musica_titulo`): o Chapéu e o Boi dançando na frente dos dois
  mundos. Dali vai pra **abertura 3D** (`abertura.tscn`, vídeo do Blender, pulável) e depois pro jogo.
- **Fase 1** Lagoa, **Fase 2** Sertão e **Fase 3** Velho Chico: um cartão anuncia a fase quando o Chapéu entra nela.
- **Batalha final** (arena no fim do Velho Chico, `Apontador.batalha`): antes, a câmera dá zoom no Boi e ele fala
  num balão grande; a música vira a da luta (`musica_chefe`, tensa). Depois a porteira fecha, o Boi bate a pata três vezes e
  investe; tromba na porteira e fica tonto — é a hora do bastão. 8 golpes amansam o Boi. A cada duas investidas ele
  acorda um calango; com metade da vida corre mais. O Boi muge quando fala (`sfx_mugido`).
- **Acessibilidade** (menu de pausa): sem tremer a tela, sem perder vida, jogo mais lento, dicas mais longas e
  **legendas de som** (cada som vira uma caixinha de texto embaixo à esquerda: `Tema.LEGENDAS`, sinal `Musica.tocou`). Filtro de **daltonismo** (protanopia, deuteranopia, tritanopia) na tela toda
  (`DALTON_SHADER` em `main.gd`). Salvo em `user://acessibilidade.cfg` (`scripts/acess.gd`).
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
