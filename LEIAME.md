# O Fuá do Boi

Tema: **folguedos alagoanos**. A Ruthe, menina alagoana apaixonada pela cultura da terra, dorme fazendo o
trabalho da escola sobre folguedos e sonha. No sonho, o **Boi do Reisado** fica avexado, se solta e faz um fuá
danado: derruba as bandeirolas, espalha as fitas e deixa os bichos arengueiros. O **Chapéu de Guerreiro** (com o
bastão de estrela) pega o beco atrás dele por dois mundos — **Lagoa Mundaú / litoral de Maceió** (coqueiros,
palafitas, jangadas) e **Sertão / Cânion do São Francisco** (paredões, sol de cordel, chão que treme no pisão).
No fim o Boi se acalma e vira amigo. Estilo xilogravura de cordel; personagens 2D chapados (`arte/2d/*.svg`). Godot 4.7.

- Não existe mais caneta: o Chapéu estica **fitas coloridas** (uma cor por fita, `Tema.FITAS`). A ponta da fita é
  um laço que voa (segue o mouse). A barra listrada no HUD é quanta fita ainda tem no chapéu.
- **Abertura**: antes de jogar, a câmera mostra o arraial em festa (barracas, fogueira, bandeirolas) e o Boi atravessa
  derrubando tudo; os destroços ficam no chão. Qualquer botão acelera a cena.
- **Casinha da Mestra** (uma no meio da Lagoa, outra no Sertão; ↑ na porta): lojinha de roupas e banca de cordel
  (pagas com espelhinhos; cordel é mais barato) e carretel de fita (1 medalha cada, cabe +50 de fita).
  Os cordéis comprados abrem num leitor com capa e páginas (`cordeis/`, fontes e domínio público em `cordeis/FONTES.md`).
- **Medalhas** são raras: só saem de dois lugares secretos lá no alto (umas fitinhas penduradas entregam), onde um
  quebra-cabeça pede pra arrumar o varal de bandeirinhas nas cores do estandarte do folguedo (golpe troca a cor).
- As Pastorinhas ficam paradas no mapa (Mestra no arraial, Contramestra perto da casinha). As dicas só aparecem no
  começo, cada uma uma vez.
- Perder: o Chapéu pula de susto, rodopia, espalha fitinha e fica com estrelinhas na cabeça; a tela fecha num círculo nele.
- **Tela de título** (`titulo.tscn`, música própria `musica_titulo`): o Chapéu e o Boi dançando na frente dos dois
  mundos. Ela vai direto pro jogo; o vídeo antigo da abertura (`abertura.tscn`) fica guardado até ser refeito no tema.
- **Fase 1** Lagoa e **Fase 2** Sertão: um cartão anuncia a fase quando o Chapéu entra nela.
- **Batalha final** (arena no fim do Sertão, `Apontador.batalha`): a porteira fecha, o Boi bate a pata três vezes e
  investe; tromba na porteira e fica tonto — é a hora do bastão. 8 golpes amansam o Boi. A cada duas investidas ele
  acorda um calango; com metade da vida corre mais. O Boi muge quando fala (`sfx_mugido`).
- A fita é listrada de 3 cores, com trama e brilho de cetim (`Modelos.mat_fita`). Na fita encantada (Q) saem
  fitinhas coloridas balançando do laço.
- **Guias**: as Pastorinhas — a Mestra (cordão encarnado) e a Contramestra (azul, nas fofocas) — andam no chão atrás
  do Chapéu e o balão aponta pra quem fala. Explicam o jogo com gíria alagoana (oxe, vixe, arretado, avexado, fuá, arengueiro, pegar o beco, leseira, massa, visse...).
- **Inimigos** (`scripts/rabisco.gd`, tabela `TIPOS`): Siri Arengueiro (Lagoa; anda de lado), Siri Casco-Duro
  (variação: 4 golpes), Calango Arretado (Sertão; dá pulinhos), Calango Vermelho (variação: pula alto e corre
  atrás), Mandacaru Espinhento (parado, cospe espinho) e Mandacaru Florido (variação: leque de 3 espinhos). O Boi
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

## Narração e vozes
- Cada legenda da abertura tem dono (`Tema.QUEM_FALA`): Narrador, Ruthe, Borracha ou Apontador. O nome aparece
  colorido em cima do texto. Textos em `Tema.TEXTOS` (`quarto_*`); os tempos em `arte/gerar_abertura.py` (`deixas`).
- Voz gravada (opcional): grave cada fala com o nome da chave (`quarto_1.wav`, `quarto_2b.m4a`...), ponha em
  `audio/voz_bruta/` e rode `powershell -ExecutionPolicy Bypass -File tools\limpar_voz.ps1`.
  Sai limpa (ruído, graves, "s", volume igual) em `audio/voz/<chave>.ogg`; abra o Godot uma vez pra importar.
  A abertura toca sozinha quando a legenda daquela chave aparece; sem arquivo, fica só a legenda.
  A legenda espera a voz terminar; a boca da Ruthe mexe nas falas dela (inclusive o bocejo, `quarto_1f`).
- Borracha e Apontador não falam português: resmungam numa língua só deles (`sfx_fala_*`, gerados por
  `tools/gen_audio.gd`). A abertura tem ~85 s, com as falas espaçadas pra dar tempo de ler.

## Onde mexer quando o tema sair
- `scripts/tema.gd` — cores e todos os textos/falas.
- `scripts/abertura.gd` — toca o vídeo da abertura (`arte/abertura.ogv`) com legendas e sons nos tempos de
  `arte/abertura_tempos.json`. Pula com Espaço/A/Esc.
- Arte 3D (Blender 5.3, visual toon com contorno). Cada script roda sozinho:
  - `arte/2d/*.svg` — Chapéu de Guerreiro, Boi, rosto, espada, giz, espelhinho e carretel (xilogravura, 2D).
    Montados como bonecos de papel em `scripts/personagens.gd`. Edite no Inkscape; o Godot reimporta.
  - `arte/gerar_personagens.py` — modelos 3D antigos (Borracha, Apontador); não são mais usados no jogo.
  - `arte/preparar_ruthe.py` — a Ruthe (do modelo "Cori the dreamer", rig com IK) → `arte/ruthe.blend`.
  - `arte/importar_moveis.py` — cama, criado-mudo, mesa e cadeira CC0 do Blend Swap → `arte/moveis.blend`.
    Licenças e o que conferir antes de lançar: `arte/LICENCAS_MODELOS.txt`.
  - `arte/gerar_abertura.py` — o quarto, a Ruthe e o sonho animados → `abertura.blend` e `abertura_tempos.json`.
    Prévia de alguns quadros: acrescente `-- --previa C:/pasta` (ou `--so 4.0,8.3` pra escolher os segundos).
  ```
  blender --background --factory-startup --python arte/gerar_abertura.py
  blender --background arte/abertura.blend -o C:/tmp/quadros/#### -a
  ffmpeg -y -framerate 24 -i C:/tmp/quadros/%04d.png -c:v libtheora -q:v 8 arte/abertura.ogv
  ```
  Renderize os quadros fora do projeto (o Godot importaria centenas de PNGs). São ~930 quadros.
- `scripts/main.gd` — layout da fase (`_montar_fase` e as listas no topo: `ESTRELAS`, `TUBOS`, `HABILIDADES`, checkpoints...).
- `scripts/coletavel.gd` — espelhinho, carretel, tubinho, mola e giz de rascunho (modelo e coleta).
- **Pendente (computador com Blender):** refazer a abertura pro tema novo — roteiro em `docs/abertura_folguedos.md`.
- Volume de música e efeitos: menu de pausa (Esc/Start).
- `tools/gen_audio.gd` — músicas e efeitos. Depois de mudar, rode:
  `godot --headless --path . --script res://tools/gen_audio.gd` e `godot --headless --path . --import`

## Testes
`godot --headless --path . res://tests/smoke.tscn` (sai com erro se algo quebrar)

Print da tela: `godot --path . -- --captura=C:/print.png --x=40 --espera=2`
(`--cabeca`, `--cabeca --sugar` e `--empurrar` mostram o desenho na cabeça, as bolhas de tinta e ela empurrando;
com `--abertura`, o print é da abertura: `godot --path . -- --abertura --captura=C:/print.png --espera=12`)
