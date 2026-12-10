# Jogo da Borracha — Design (pré-tema)

Data: 06/12/2026 · Engine: Godot 4 · Tema da jam: revelado em 10/12 às 13:00

## 1. Intenção e porquê

Jogo de plataforma para uma game jam. O tema só sai em 10/12 às 13:00, então até lá construímos
**uma fase completa com todos os sistemas funcionando** e, depois do tema, revestimos o mundo, escrevemos a
história e criamos as fases finais em cima disso.

Inspiração: jogos de plataforma em que o jogador **desenha objetos que viram física** num mundo 2D, com o
herói em 3D. Usamos a mecânica e o gênero, mas **personagens, visual e nomes são 100% nossos** (nada de
nomes, personagens, arte ou música de jogos existentes).

## 2. Objetivos, não-objetivos e anti-objetivos

**Objetivos (antes do tema)**
- Uma fase jogável do começo ao fim com: andar/pular/subir em beiradas, desenhar com a caneta, tinta
  limitada e refis, ataque com o corpo, inimigos desenhados pelo vilão, encontro com o vilão, guias que
  ensinam, abertura curta (piada do lado azul), música adaptativa, controles Xbox/PS/genérico/teclado+mouse.
- Tudo feito por código: modelos, texturas, ícones de controle, música e efeitos sonoros.
- Fácil de reskinar: cores, textos e falas ficam em poucos lugares óbvios.

**Não-objetivos (agora)**
- História final (vem com o tema).
- Várias fases (só depois do tema).
- Editor de fases, menu de opções completo, salvar progresso, localização além de PT-BR.

**Anti-objetivos (seria fracasso mesmo funcionando)**
- Tutorial que trava o jogo com caixas de texto longas.
- Desenhar ser impreciso ou frustrante no controle.
- Parecer cópia de outro jogo.
- Mostrar "Espaço" pra quem está de controle (ou ícone de Xbox pra quem usa PS).

## 3. Restrições

- **Godot 4.3+** (usar a versão estável mais recente; precisa de `AudioStreamInteractive` /
  `AudioStreamSynchronized` para a música adaptativa). Linguagem: **GDScript**.
- Sem artista nem músico: todo asset gerado por código.
- Plataforma alvo: **PC Windows**; exportação web como bônus se não custar caro.
- Evento presencial (Sebrae Alagoas): 10/12 13h–22h, 11/12 08h–22h, 12/12 08h–19h. Horário exato da
  entrega não consta no regulamento (assumir até 12/12 19h).
- **Regulamento (itens 1 e 4): o jogo deve ser criado "do zero" e "desenvolvido durante o evento".**
  Construir os sistemas antes do tema pode violar isso. **Decisão do usuário (06/12): construir mesmo assim,
  ciente do risco de desclassificação.**
- Avaliação (pesos): tema 2, diversão 2, criatividade 2, arte e som 1, completude 1.

## 4. Abordagens consideradas

| Abordagem | Troca | Decisão |
|---|---|---|
| **Fatia vertical**: 1 fase curta com todos os sistemas | Pouco conteúdo antes do tema, mas tudo testado | **Escolhida** |
| Editor de fases primeiro | Acelera fases depois do tema, mas gasta o tempo que a mecânica precisa | Descartada |
| Várias fases já agora | O tema provavelmente invalida boa parte | Descartada |

**3D dentro do 2D** — escolhido: cena **toda 3D com câmera ortográfica** de lado; o caderno é um plano com
textura; todo movimento e física travados no plano X/Y (Z fixo). Descartados: jogo 2D com o personagem
renderizado num SubViewport (física entre desenho e herói fica frágil) e sprites pré-renderizados (perde o
contraste 3D).

## 5. O que foi decidido

### 5.1 Mundo
- **Folha de caderno**: fundo branco, pautas azul-claro horizontais, margem vermelha vertical à esquerda,
  furinhos de fichário opcionais. Plataformas/chão desenhados como traços de caneta/lápis sobre o papel
  (contornos pretos simples). Tudo em branco/neutro até o tema.
- O mundo é plano; herói, vilão, caneta e inimigos têm volume e projetam sombra suave no papel.

### 5.2 Heroína: a Borracha
- Barra comprida de borracha com **pontas chanfradas** (corte diagonal), quinas levemente arredondadas,
  metade **vermelho vivo** e metade **azul vivo**, sem marca nem texto (referência: borracha escolar de duas cores).
- Olhinhos (na face lateral, perto da divisa das cores), **bracinhos e perninhas** finos.
- Modelo e animação **procedurais** (peças separadas animadas por código/AnimationPlayer): balanço ao andar,
  estica no pulo, **amassa ao cair** (é de borracha).
- **Movimentos**: andar, pular, **agarrar beirada** (pendura com os bracinhos; jogador escolhe subir ou soltar)
  e subir com animação.
- **Ataque com o corpo**: investida de lado em que o **lado vermelho** bate e "esfrega" o inimigo; no ar,
  queda de quina sobre o inimigo. O **vermelho apaga lápis** → destrói os desenhos do vilão (com farelinhos de borracha).
- **Vida**: sugestão do construtor (ver §6).

### 5.3 A caneta "PIC"
- Caneta tipo esferográfica cristal genérica, marca fictícia **PIC**, tubo **transparente** que mostra o
  **nível de tinta** (a tinta baixa visivelmente). Ela é 3D e flutua como a ponteira de desenho.
- **Desenhar**: segurar → traço segue a ponta; soltar → o traço vira **objeto com física** (cai, rola, serve
  de ponte, rampa, peso, alavanca). Gasta tinta proporcional ao comprimento; sem tinta, não desenha.
- Desenhos de caneta são **permanentes** (nem a borracha apaga — ver piada do lado azul).
- **Refis** de tinta espalhados pela fase.
- Entrada: **mouse** (botão esquerdo desenha) no PC; no controle, **analógico direito move a ponta e o gatilho
  direito desenha**.

### 5.4 Vilão: o Apontador
- Um **apontador** 3D malvado que usa um **lápis** como arma: ele **desenha inimigos** que ganham vida.
- Inimigos: **rabiscos de grafite** malvados (cinza, traço tremido). Apagados pelo lado vermelho da borracha.
- Na fase de teste: o Apontador aparece, desenha uma leva de inimigos e foge (encontro, não luta final).

### 5.5 Guias: os Doodles
- Rabiscos vivos que moram na **margem do caderno**. Aparecem perto do jogador, **desenham a dica na hora**
  (ícone do botão certo + gesto) e somem, **sem pausar o jogo**. Falas curtíssimas.
- Um deles é **fofoqueiro** e acredita em tudo — é ele quem conta a lenda do lado azul.

### 5.6 Abertura (pulável)
1. Doodle fofoqueiro: "Sabia que o lado azul apaga caneta?!"
2. A caneta PIC desenha algo; a borracha esfrega com o **lado azul**…
3. …e só **mancha**: borrão azul feio no caderno. Reação de vergonha.
4. Ensina na prática: desenhos de caneta são permanentes. Segue direto para a gameplay.
- Curta (≈20–30 s), pode ser pulada com um botão. História "de verdade" vem depois do tema.

### 5.7 Controles e ícones
- Suporte a **teclado+mouse, Xbox, PlayStation e genérico**.
- **Detecção automática** do tipo pelo nome do controle; os **ícones na tela e nos tutoriais trocam
  na hora** conforme o último dispositivo usado (mexeu no mouse → ícones de teclado; apertou o controle →
  ícones do controle).
- Controle **genérico**: o jogador escolhe se os ícones seguem layout **Xbox ou PS**.
- Tutoriais mostram o **desenho do controle escolhido apontando o botão** (não o texto "Espaço").
- Ícones desenhados por código (A/B/X/Y coloridos; ✕ ○ □ △; teclas).

### 5.8 Música e som
- Trilhas animadas geradas por código, em **camadas sincronizadas** (base, ritmo, melodia).
- **Estados**: explorando → camadas leves; **lutando** (inimigos próximos) → entram camadas de ação; **morte**
  → jingle curto de derrota; **vitória/fim de fase** → jingle; abertura → tema próprio.
- Trocas no compasso, sem corte seco.
- Efeitos: passos, pulo, amassar, traço de caneta, tinta acabando, apagar, inimigo apagado, refil.

### 5.9 Adaptação ao tema
- Paleta, textos/falas e lista de fases centralizados para trocar rápido depois de 10/12 13:00.
- Ideias de tema para a mecânica: "apagar/esquecer", "imperfeição", "criar/controle", "o que fica marcado".

## 5.10 Decisões do Claude (revisáveis)
- **Fixar desenhos**: todo traço é corpo físico livre. A fase tem **tachinhas** (percevejos) — um traço
  desenhado por cima de uma tachinha gira em torno dela (alavanca, gangorra, ponte presa).
- **Não travar o jogador**: refis reaparecem após uns segundos; botão de **recomeçar do checkpoint**
  (desenhos do trecho somem ao recomeçar).
- **Lado da borracha**: o modelo espelha ao virar, então o **vermelho sempre vai à frente** no ataque.
  O azul não tem uso de gameplay (só a piada da abertura).
- **"Gerado por código"**: scripts geram **arquivos** (WAV, PNG/SVG, malhas) que ficam no projeto;
  nada é sintetizado em tempo real. Carrega rápido e funciona na exportação web.
- **Alcance da caneta**: qualquer ponto **visível na tela**. No controle, a ponta nasce perto da borracha
  e o analógico a move com aceleração; a câmera enquadra o suficiente para os puzzles.

## 6. Deixado para o construtor
- Número de vidas/corações, checkpoints e respawn (sugestão: 3 corações, buraco = morte, checkpoint por trecho).
- Formato exato do colisor dos desenhos (cadeia de cápsulas, polígono convexo etc.) e limites
  (não desenhar dentro de paredes/herói, comprimento máximo).
- Tamanhos, velocidades, gravidade, custo de tinta por metro, ritmo das músicas.
- Layout exato da fase de teste (deve ensinar: andar → pular → beirada → desenhar ponte → refil → inimigos → Apontador).
- Estrutura de pastas e de cenas.
