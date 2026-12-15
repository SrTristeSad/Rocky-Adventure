# Rocky Adventure — v0.57.1

Projeto Godot 4.3+ (GDScript, renderizador Compatibility). Hero Knight e High Forest são a base visual medieval oficial. Os cinco atlas preparados na v0.24 estão integrados em `assets/fantasy/` e são obrigatórios para iniciar e validar o jogo. Não é necessário instalar um ZIP de arte à parte.

## Executar
1. Extraia o ZIP em uma pasta.
2. Abra o Godot 4, clique em Importar e selecione `project.godot`.
3. Pressione F6 na cena Main ou F5 para executar o projeto.

## Controles
- A/D ou setas: mover; Espaço/Z: pular (segure para alcançar maior altura).
- W/S ou setas para cima/baixo: nadar. Espaço também faz subir.
- X/J: atacar; K/Ctrl: defender; L/Shift: esquivar (Hero Knight); C/F: puxar-se até um anel iluminado; V: entrar/sair de passagem secreta; R: reiniciar a fase; Esc: pausar.
- Celular: direcional de toque com diagonais para natação; botões independentes de ataque, salto, defesa, esquiva, gancho, interação, item e pausa. Gancho, interação e item aparecem conforme a fase e equipamento; defesa/esquiva exigem o Hero Knight. Modo automático em Android/iOS. No PC, Esc > Toque: ligado permite testar com o mouse e teclado simultaneamente.
- B: abrir a oficina na seleção de fases ou ativar o módulo equipado durante a fase.
- Controle: direcional, A para pular, X para atacar, Y para usar os anéis, LB para atravessar passagens secretas e B para oficina/módulo.
- Seleção de fases: Q/E ou LB/RB alternam regiões; use os botões, o mouse ou a navegação de foco por teclado/controle. Escolha uma fase disponível e pressione Jogar fase, ou use Continuar campanha. Após vencer uma fase, Próxima fase abre diretamente a próxima fase incompleta acessível.

## Campanha — 30 fases, um objetivo

Hero Knight precisa atravessar seis regiões e recuperar o Núcleo de Energia, protegido pelo guardião da fortaleza vulcânica. Cada região tem cinco fases: a primeira libera dois caminhos; ambos precisam ser concluídos para liberar a quarta, que leva ao portão regional (ou ao guardião final). O portão da região anterior libera a primeira fase da próxima. Não é possível acessar a fase 30 antes de concluir o restante da campanha.

### Região 1 — Floresta
- 1-1: **Bosque dos Saltos** — Use a corrente, procure o caminho alto e cuidado com os saltos.
- 1-2: **Copas Suspensas** — Suba pelas copas; as molas vencem saltos altos.
- 1-3: **Vale dos Espinhos** — Derrube a árvore rachada com a corrente para criar uma ponte.
- 1-4: **Trilha dos Canhões** — Use as plataformas para escapar dos disparos.
- 1-5: **Portão da Floresta** — Derrote todos os guardas para liberar o portal.

### Região 2 — Deserto
- 2-1: **Deserto dos Ventos** — Observe as rajadas e os disparos dos cactos. A corrente bloqueia projéteis.
- 2-2: **Dunas Instáveis** — Use as pedras acima da areia movediça.
- 2-3: **Templo das Engrenagens** — Acione os botões nas galerias e desative a saída.
- 2-4: **Tempestade de Areia** — Chegue ao abrigo antes do tempo acabar.
- 2-5: **Pirâmide do Selo** — Recupere a chave no topo da pirâmide.

### Região 3 — Montanhas de Gelo
- 3-1: **Picos de Vidro** — Atravesse as pontes antes que o gelo desabe. Não há inimigos.
- 3-2: **Lago Congelado** — Não pare: o gelo fino quebra sob seus pés.
- 3-3: **Teleféricos do Pico** — Solte as travas das pontes suspensas ou use os anéis da corrente; não há inimigos.
- 3-4: **Descida da Geada** — Desça com cuidado: gelo, velocidade e armadilhas.
- 3-5: **Bastião de Gelo** — Derrote os guardas e atravesse o bastião.

### Região 4 — Costa Submersa
- 4-1: **Ruínas Submersas** — A chave está no fundo. Desvie dos tubarões e volte à superfície para respirar.
- 4-2: **Ilhas da Maré** — Controle as três comportas, esvazie a lagoa central e acione a bomba do fundo. Não há inimigos.
- 4-3: **Gruta do Mergulho** — Busque a chave; bolhas verdes repõem oxigênio.
- 4-4: **Canais do Relógio** — Atravesse os canais antes de acabar o tempo.
- 4-5: **Santuário da Corrente** — Acione três botões nas ruínas para abrir o selo.

### Região 5 — Minas Abandonadas
- 5-1: **Mina dos Interruptores** — Use o disparo dos canhões para romper duas barricadas; acione os três interruptores.
- 5-2: **Poço das Elevatórias** — Acione a máquina, observe o carrinho romper a barricada e atravesse com as elevatórias.
- 5-3: **Câmara das Faíscas** — Desligue os circuitos A e B, desvie das serras e recupere a chave.
- 5-4: **Túneis do Alarme** — Fuja antes que o alarme feche o túnel.
- 5-5: **Central de Segurança** — Destrua os guardas e acione dois interruptores.

### Região 6 — Fortaleza Vulcânica
- 6-1: **Rios de Lava** — Use as ilhas e as plataformas sobre os rios de lava.
- 6-2: **Caldeira Desmoronando** — Escape de dois colapsos em cadeia e escolha a rota inferior ou a ponte energizada pelo contrapeso.
- 6-3: **Torres da Fortaleza** — Suba as torres e desative os três mecanismos.
- 6-4: **Última Linha de Defesa** — Elimine a defesa final para entrar na forja.
- 6-5: **Forja do Guardião** — Derrote o guardião e recupere o Núcleo de Energia.

Três cristais opcionais por fase (90 ao todo). Três tentativas por fase. A morte restaura coleta, caixas, inimigos, botões, chave e chefe ao estado do último checkpoint; o temporizador é reiniciado quando há limite de tempo. O novo save é `user://rocky_campaign.cfg`, separado do save antigo `user://rocky_progress.cfg`, que permanece intacto. A campanha começa do início, para que a expansão não seja desbloqueada por registros da versão de seis fases.

## Editar
`levels/01.json` até `30.json` são mapas com geometrias próprias. Todas as coordenadas são medidas em tiles de 16 pixels; os pontos de spawn e inimigos usam os pés como referência. `ground` contém retângulos `[x,y,largura,altura]`. Retângulos de altura 1 são plataformas unidirecionais. `moving` adiciona `[deslocamento_x,deslocamento_y,periodo_em_segundos]`; `enemies` usa `[x,y,limite_esquerdo,limite_direito,tipo]`; `wind` adiciona força horizontal. `coins`, `gems`, `checkpoints` e `switches` contêm pontos. `boss` usa `[x,y,limite_esquerdo,limite_direito,perfil,início_da_arena,fim_da_arena]`; `boss_name` é o nome exibido no HUD.

Scripts separados em controlador do jogo, mundo, personagem, plataformas, inimigos, chefe e utilidades de arte. As fases são construídas na execução a partir dos JSONs, sem TileMap editável visualmente no editor. A seleção de fases agora utiliza controles nativos do Godot, sem mapa-múndi ou deslocamento de personagem entre marcadores. Os antigos PNGs regionais permanecem apenas como referências artísticas, sem uso na interface. A arte é mantida como arquivos PNG e o robô inclui o fonte Aseprite.

## Licenças e testes
Os dois pacotes foram fornecidos pelo usuário: Rocky Roads e Ball and Chain Bot. Os arquivos ZIP recebidos não continham termos de licença. Confirme a licença com os autores antes de distribuir, publicar ou comercializar. Este é um protótipo para uso privado; nenhuma licença adicional é atribuída à arte.

O projeto foi submetido a verificações estáticas e de conteúdo conforme `tools/validate.py`. A execução real no Godot deve ser confirmada pelo usuário caso o motor não esteja disponível no ambiente de criação.

Ao criar uma predefinição de exportação, inclua os arquivos não reconhecidos como recursos com o filtro `levels/*.json`. Nenhum executável, APK ou predefinição de exportação foi produzido nesta versão.

## Mudanças 0.2
O personagem usa as sete animações originais do Ball and Chain Bot. Pulo e natação reutilizam frames de corrida porque os arquivos não incluem animações específicas. O ataque tem preparação e duas varreduras visuais; inimigos normais recebem um golpe, o guardião só recebe dano na recuperação. As seis fases originais foram mantidas.

## Mudanças 0.3
- A corrente não atravessa paredes sólidas. O golpe respeita o sentido escolhido na hora do ataque e possui uma pequena recuperação. A barra abaixo do HUD indica quando o ataque está pronto.
- Caixas quebráveis nos mapas terrestres concedem moedas ou reparo. As caixas permanecem quebradas até reiniciar a fase.
- Os três interruptores da mina agora exigem um golpe de corrente.
- `crates` nos JSONs usa `[x,y,recompensa]`, com `coin` ou `repair`.

## Histórico da v0.4 — mapa-múndi e desafio
- O seletor em lista foi substituído por uma ilha explorável, com caminhos ramificados. Setas/WASD movem o robô; Enter ou Espaço entram na fase selecionada. Clique em uma fase para caminhar até ela, depois clique nela novamente ou em ENTRAR. Fases concluídas permanecem disponíveis.
- O Bosque libera o Deserto e o Gelo. O Deserto libera as Ruínas, o Gelo libera a Mina. A Forja exige concluir as Ruínas e a Mina. O progresso salvo na v0.3 é reconhecido pelos registros de conclusão.
- Sprites dos inimigos possuem perfis de orientação, dimensão, linha e sequência de quadros. Cactos e canhões são estacionários e disparam projéteis telegrafados. Cobras e pinguins investem; morcegos e aves voam; tubarões patrulham a água. Inimigos resistentes precisam de dois golpes.
- Três tentativas, menos checkpoints nas fases terrestres e restauração de estado após perder uma vida. O chefe recebe seis golpes e realiza investidas mais rápidas na segunda metade da luta.
- O Bosque foi reconstruído com 25 retângulos de terreno, superfícies em diferentes alturas e cristais no percurso superior. As demais fases receberam novas ameaças.
- Interface com ícones originais, barra da corrente e dica temporária. Atlas de neve corrigido; o terreno sólido não apresenta vazios de preenchimento nas laterais.
- O mapa-múndi é uma composição original. A referência a Super Mario Bros. 3 é de navegação e progressão; não há sprites, mapas ou código do jogo da Nintendo no projeto.
- Validação estática: `python tools/validate.py`. Não equivale a teste de execução no Godot. Para validar de verdade, abra a cena principal e teste navegação, salvamento, animações, colisões e todas as fases.

## Mudanças 0.5 — expansão da campanha

- Seis regiões com cinco fases cada; 24 novos mapas e as seis fases anteriores redistribuídas (1, 6, 11, 16, 21 e 30). O objetivo final é recuperar o Núcleo.
- Novas mecânicas nos arquivos JSON: `springs` ([x,y]), `pulse` ([x,y,largura,altura,periodo,desfase]), `air_pockets` ([x,y,largura,altura]), `time_limit` (segundos), `clear_enemies` (booleano). Portões podem exigir múltiplas condições simultaneamente.
- HUD adapta os indicadores de tempo, ar, guardas e interruptores; o mapa avança para a próxima fase incompleta acessível quando uma fase termina.
- Validação estática: `python tools/validate.py`. Teste de instanciação no motor (após importar): `godot --headless --path . --script res://tools/smoke.gd`. O teste Godot foi incluído, mas não executado neste ambiente. As rotas estáticas não simulam colisões, tempos de salto ou combate.

## Mudanças 0.6 — identidade da corrente e qualidade das fases

- O Ball and Chain Bot pode puxar-se até anéis de tração destacados em sete fases (1-2, 2-2, 3-2, 3-3, 5-2, 6-1 e 6-3). C/F ou Y inicia a tração; C/F novamente ou pulo libera a corrente. O alcance é de 132 pixels, há recuperação e no máximo dois usos por salto. A corrente de tração não atravessa terreno sólido nem portões. Plataformas de mão única podem ser atravessadas por baixo. A pose de corrida original é reutilizada durante a tração; não existe animação própria de gancho no pacote.
- Três fases receberam plataformas altas adicionais e cristais reposicionados; o trajeto principal e os objetivos originais continuam válidos.
- Serras em trilhos nas fases 2-3, 5-3 e 6-4, usando três quadros de 34x34 do sprite original.
- Efeitos animados dos pacotes para passos, pousos, moedas, cristais e entrada/saída da água. Neve, areia, brasas e poeira ambiente, câmera com antecipação horizontal e decoração adicional nas fases terrestres iniciais. O HUD mostra a posição horizontal aproximada, título de fase e comando de tração quando disponível.
- Medalhas opcionais: 1 pela conclusão, +1 pelos três cristais na mesma tentativa de fase, +1 por concluir sem perder tentativa. O melhor resultado fica salvo e a medalha completa aparece no mapa. O save `user://rocky_campaign.cfg` e a progressão de 30 fases são mantidos; registros antigos não recebem retroativamente as medalhas de desempenho.
- Campos JSON: `anchors` lista `[x,y]` em tiles; `saws` lista `[x,y,dx,dy,periodo,desfase]` em tiles e segundos. Os anéis e serras são componentes do mundo, não arquivos gráficos independentes.
- Validação estática ampliada para os anéis, trilhos, atlas de efeitos e preservação das dependências; teste de execução no Godot permanece pendente.


## Mudanças 0.7 — guardiões regionais

- As fases 1-5, 2-5, 3-5, 4-5, 5-5 e 6-5 têm arenas próprias, com um checkpoint antes de cada combate. Os mapas anteriores, cristais, chaves, interruptores, objetivos de eliminar guardas e caminhos da campanha permanecem. O portão final exige derrotar o guardião além das condições que já existiam.
- Bosque: urso com investida horizontal (4 PV). Deserto: sentinela cacto com leque de três espinhos (4 PV). Gelo: urso polar que salta para o ponto marcado e libera ondas baixas de gelo (5 PV). Costa: tubarão que acompanha a profundidade do robô e investe horizontalmente (5 PV), em uma piscina com duas bolsas de ar. Minas: canhão que alterna rajadas baixas e altas (5 PV). Fortaleza: guardião de fogo que alterna ondas bilaterais e rajadas de chamas (6 PV), com maior pressão na segunda metade da luta.
- Guardiões telegrafam seus ataques; a corrente só causa dano durante a recuperação. A janela é verde no cenário e no HUD. Golpes por cima também funcionam contra os dois ursos e a sentinela de aço. Projéteis dos guardiões ficam restritos à arena e desaparecem após a derrota, sem remover projéteis normais.
- O HUD tem nome, barra segmentada de vida e instrução contextual; os finais regionais são marcados como CHEFE no mapa. Todos os guardiões reutilizam os sprites originais; o chefe final passa a usar `fire_big.png` no lugar do urso, que agora protege o primeiro mundo.
- Save da campanha preservado. Fases anteriormente concluídas não são bloqueadas novamente; para enfrentar os guardiões novos em regiões já concluídas, entre nelas pelo mapa.
- `tools/validate.py` verifica os seis perfis, limites, arenas, água, sprites, requisitos anteriores e continuidade do terreno. `tools/smoke.gd` ganhou testes de instanciação, transições de ataque, portões e restauração por checkpoint. O teste do motor ainda precisa ser executado em uma instalação Godot 4.3+.


## Mudanças 0.8 — esconderijos e exploração opcional

- Doze esconderijos, dois por região, com salas independentes e entradas disfarçadas de tijolos rachados. Ataque a entrada com a corrente e use V (LB no controle) junto dela para entrar; use o mesmo comando junto à porta de saída para retornar ao ponto original.
- Os baús precisam ser atingidos pela corrente e rendem oito moedas, uma única vez por tentativa. As salas terrestres incluem plataformas em alturas diferentes e espinhos; as duas salas costeiras têm água e bolsas de ar. A entrada não é obrigatória para concluir nenhuma fase.
- Entrar e sair preserva vida e oxigênio, sem conceder cura gratuita. A perda de uma tentativa restaura o estado do último checkpoint, inclusive entrada, baú e moedas. O tesouro encontrado só é registrado permanentemente ao concluir a fase.
- O mapa mostra os baús já recuperados e o total de 12 tesouros. O save anterior é compatível; conquistas antigas e os seis guardiões permanecem. Os 90 cristais e as 90 medalhas não mudam.
- JSON `bonus`: `entry` é a posição no mapa principal; `spawn`, `chest`, `ground`, `hazards`, `water` e `air_pockets` usam coordenadas em tiles relativas a uma sala isolada de 30 tiles de largura. `reward` é o número de moedas do baú. A sala fica fora dos limites de movimento/câmera do percurso principal; as transições trocam esses limites temporariamente.
- Validação estática adicional: suporte e espaço livre nas entradas, geometria e caminhos aproximados das salas, conservação das fases originais e dimensões dos sprites. O smoke test cobre transições, recompensa única, preservação de vida/ar e rollback/restauração de checkpoints; ainda deve ser executado com Godot.


## Mudanças 0.9 — oficina e módulos consumíveis

- A oficina é acessível pelo botão B no mapa (teclado/controle ou clique). Escolha um módulo para levar à próxima fase. Não há cobrança na seleção: pressione B durante a fase para comprar e ativar o módulo, uma vez por partida da fase.
- Reparo portátil: custa 5 moedas, restaura 1 PV, não pode ser usado com vida cheia. Escudo de emergência: custa 8, absorve um golpe por até 12 segundos, mas não evita lava ou quedas que causam perda direta da tentativa. Turbo: custa 6, acelera apenas os tempos de recuperação da corrente e de recarga do gancho por 12 segundos; não altera alcance, força, velocidade de corrida, altura do salto ou os quadros de ataque.
- A moeda da oficina é a soma dos melhores resultados de moedas das fases concluídas, menos os gastos. Uma repetição só aumenta o saldo pela diferença positiva em relação ao recorde anterior; mortes, reinícios e abandonos não creditam as moedas da fase. Tesouros e moedas conquistados antes da v0.9 são reconhecidos automaticamente pelos registros existentes. O saldo é finito por design; módulos são opcionais e não desbloqueiam nenhum objetivo obrigatório.
- A compra é gravada antes de aplicar o efeito; se salvar falhar, não há cobrança. A morte restaura o checkpoint sem restituir o módulo ou a moeda gasta, e elimina efeitos temporários. Entrar/sair de esconderijos mantém o efeito restante. Pausar não consome duração. O custo e a seleção são persistidos em `workshop` no mesmo arquivo de progresso; saves antigos continuam válidos.
- HUD sinaliza o módulo equipado, o saldo insuficiente, o uso e a duração restante. O mapa exibe o acesso à oficina e saldo; a tela de conclusão exibe a diferença de moedas creditada. Nenhum mapa, arte, guardião, cristal, medalha ou esconderijo foi substituído.
- Validação estática e smoke test de oficina incluídos; o teste do motor precisa ser executado em uma instalação Godot 4.3+.


## Mudanças 0.10 — acontecimentos durante as fases

- Fase 2-4: a tempestade de areia avança da esquerda para a direita depois de um aviso de 1,8 segundo. Fase 5-4: a barreira de segurança avança pelo túnel. Ambas permanecem com seus limites de tempo e checkpoints. Atingir a zona segura antes da saída encerra a perseguição; ser alcançado custa uma tentativa, assim como cair na lava. Ao reiniciar de um checkpoint, a ameaça recebe nova distância de segurança e novo aviso.
- Fase 3-4: três pingentes de gelo caem após um aviso de 0,95 segundo. Fase 6-1: quatro brasas em queda, também telegrafadas. As armadilhas são de uso único por tentativa e são rearmadas após uma morte. Um contato causa dano normal, sujeito ao escudo e à invulnerabilidade; os tesouros e objetivos não mudam.
- HUD mostra o aviso e a distância da perseguição. A arte usa os sprites originais de tornado, pingentes de gelo, bola de fogo e exclamação.
- Dados editáveis: `chase` usa `start` e `end` em tiles, `speed` em pixels/segundo, `kind` (`sand` ou `alarm`) e `warning`. `falling_traps` usa `[x,y,altura_da_queda,tipo]` em tiles, com `ice` ou `fire`. `scripts/stage_events.gd` centraliza as máquinas de estado. Os eventos são suspensos em salas secretas; não alteram as moedas, a campanha ou os dados de salvamento.
- Quatro mapas receberam eventos; os 26 demais continuam inalterados. Validação estática de geometria, velocidades e integração; smoke test adicional para os estados e reset. O teste de motor e o balanceamento em jogo ainda estão pendentes.


## Mudanças 0.11 — direção artística das regiões

- Seis paisagens de fundo inéditas, com paletas próprias e duas camadas de paralaxe independentes. As texturas são desenhadas em resolução nativa, sem o antigo redimensionamento fracionário.
- Trinta ilustrações de arquitetura pixel art: cabanas e torres de madeira, templos e obeliscos, estações de montanha e bastiões, ruínas e naufrágios, estruturas industriais e fortalezas vulcânicas. Cada fase recebe uma composição de três marcos decorativos, com um marco característico próprio.
- A arquitetura é apenas cenário, em paleta de baixo contraste, atrás do terreno, dos itens e dos personagens. Não altera colisões, rotas, obstáculos, chefes, controles ou objetivos. Os marcos subaquáticos têm tonalidade diferente; a água recebe faixas de profundidade e pequenos reflexos animados. As salas secretas conservam seus fundos próprios.
- Os 30 JSONs de jogabilidade, o salvamento e a arte original do protagonista não foram alterados. Os novos recursos estão em `assets/scenery/`, com posições editáveis em `stages.json`. O script `tools/build_scenery.py` (Pillow) permite regenerar a arte e as composições; não é necessário para jogar.
- Validação estática de dimensões, composição, cobertura e integração. O teste visual no motor ainda é necessário.

## Mudanças 0.12 — inimigos reativos

- Cactos e canhões só iniciam ataques com linha de visão, fixam a direção durante o aviso e cancelam disparos se o jogador sair da linha de visão.
- Cobras e pinguins anunciam investidas por 0,42 s, não invertem a direção durante a investida e descansam por 0,85 s; o tom azul indica recuperação.
- Morcegos, aves, peixes e tubarões acumulam alerta antes de perseguir. A perseguição dura até 1,65 s, respeita os limites do mapa e não arrasta nadadores para fora da água.
- As 30 fases e seus dados não foram alterados. Teste de execução e balanceamento pendentes.

## Mudanças 0.13 — plataforma e quebra-cabeças físicos

- O objetivo é recuperar o Núcleo com fases divertidas e variadas, não reproduzir as mecânicas de Mario. Saltar sobre inimigos não causa dano; a corrente é o ataque do robô, inclusive contra guardiões vulneráveis.
- Fase 1-1: empurre uma caixa de contrapeso (segurando a direção ao lado dela) até a placa para abrir o portão. O trecho inicial não tem inimigo patrulhando a área do enigma.
- Fase 2-3: puxe um contrapeso azul com X/J, uma movimentação por golpe, depois empurre o segundo até a placa. Os interruptores e o tesouro existentes permanecem.
- Contrapesos têm colisão, percorrem trilhos horizontais e abrem portões de forma permanente até reiniciar. Checkpoints restauram posições e estado das placas. O mapa-múndi continua como seleção; 30 fases, chefes, sprites e save preservados.
- `puzzles` em cada JSON contém `mode` (push/pull), `weight` e `plate` ([x,y] em tiles), `rail` ([x_min,x_max]) e `door` ([x,y,w,h]). Geometria verificada estaticamente; interação e colisão precisam de testes no Godot. Corrigida a assinatura inválida de teste_scenery no smoke test anterior.

## Mudanças 0.14 — o cenário como parte da jogabilidade

- Fases 5-2 e 5-3 não têm inimigos. O desafio é de navegação e mecanismos ambientais; ambas mantêm os três cristais, o mapa, o progresso e os obstáculos principais.
- 5-2: use a corrente na alavanca. A engrenagem gira, libera um carrinho suspenso, que rompe uma barricada. A animação de colapso precede a remoção da colisão e energiza a primeira elevatória, até então parada. O jogador mantém controle do robô. O carrinho e os destroços são elementos de cena, não causam dano nem são montáveis.
- 5-3: desligue os dois circuitos identificados por A e B. Cada um desliga duas zonas de descarga e altera os indicadores do cenário. A chave continua necessária, e a saída também exige os dois circuitos. As serras permanecem perigosas.
- `scripts/machines.gd` centraliza a sequência e os circuitos. `machines` contém `lever`, `cart_start`, `cart_end`, `barricade` e `lift` (índice de elevatória, começando em zero). `relays` contém `lever`, `label` e `pulses` (índices, começando em zero). Coordenadas de mapas em tiles de 16 pixels. Checkpoints preservam mecanismos completos e reiniciam os incompletos.
- Verificação geométrica estática e testes de máquina de estados adicionados ao smoke test. Teste no Godot ainda pendente.

## Mudanças 0.15 — cenário transformável

- 1-3: primeiro abismo ampliado; a corrente derruba uma árvore marcada, cujo tronco vira uma ponte com colisão ao pousar. Copa e queda são visuais e não causam dano. O primeiro cristal foi reposicionado; os três permanecem acessíveis.
- 3-1: fase sem inimigos. Dez trechos de gelo racham ao sustentar o robô, perdem colisão e desabam visualmente. Não reaparecem na tentativa; o reinício ou checkpoint recupera as estruturas. As outras fases preservam seu comportamento original.
- `tree_bridges` define `root` e `length` em tiles; `collapse_fragile` ativa o gelo permanente. Checkpoints preservam árvores já caídas. A campanha e o formato do save não mudam.
- Geometria e rotas aproximadas verificadas; validador e smoke test atualizados, ainda não executados no motor.

## Mudanças 0.16 — comportas e reservatórios

- 4-2: fase sem inimigos. Primeira e terceira lagoas começam vazias; a válvula do banco ou a válvula de emergência no fundo inicia o enchimento. A segunda começa cheia. É preciso esvaziá-la, ativar a bomba no fundo e aguardar a água subir; ao estabilizar, a barreira da margem oposta abre.
- Nível de água animado a 48 pixels/s, ligado ao mesmo volume usado pela natação. Válvulas, tubulações, medidores de nível e fluxo visível acompanham as transições. A saída exige os três reservatórios concluídos. Os três cristais, moedas e checkpoints originais são mantidos. A cabeça acima da superfície agora recupera oxigênio mesmo com os pés submersos.
- `waterworks` usa `pool` (índice do retângulo `water`), `mode` (`fill` ou `cycle`), `bank`, `bottom` e, no ciclo central, `barrier`. O retângulo original define o nível máximo. Estados e nível parcial são armazenados nos checkpoints. Sem simulação geral de fluidos; os níveis seguem volumes definidos no mapa.
- Geometria e margens aproximadas de natação verificadas estaticamente; smoke test e validador ampliados. Execução no Godot pendente.

## Mudanças 0.17 — pontes suspensas

- 3-3: fase sem inimigos. As duas primeiras plataformas automáticas foram substituídas por pontes suspensas com colisão unidirecional em AnimatableBody2D. A primeira usa uma trava; a segunda, duas travas em alturas diferentes, atingidas com golpes distintos da corrente. Ao liberar todos os cabos, a ponte desce gradualmente até os apoios. A terceira plataforma móvel, molas, quatro anéis, cristais e sala secreta continuam disponíveis. Não há obrigação artificial de soltar todas as travas para terminar a fase.
- `suspended_bridges` define `deck` ([x,y,w,h]), `landing_y`, `locks` ([x,y] de cada trava), e `label`; medidas em tiles. As posições e travas, inclusive durante a descida, integram o checkpoint. Cabos e mecanismos são animados por estados determinísticos, não por simulação de cordas.
- Verificação geométrica e de conectividade aproximada realizada em JavaScript. Validador Python e smoke test ampliados; execução no Godot ainda pendente.

## Mudanças 0.18 — inimigos que modificam o cenário

- 5-1: duas barricadas sólidas bloqueiam a mina. Os dois canhões vinculados a elas ficam blindados enquanto necessários. Entre na faixa marcada, espere a linha de mira aparecer e desvie. Depois do aviso, o canhão dispara mesmo que Rocky saia da linha de tiro. Somente o projétil daquele canhão, ao atingir diretamente a barricada correspondente, rompe a estrutura; o canhão então desliga e deixa de causar dano. O restante dos inimigos conserva sua IA normal.
- Mantidos os três interruptores, as plataformas, o checkpoint, os cristais e a sala secreta. A saída exige as duas barricadas e os três interruptores. O último espinho foi removido para liberar a área do segundo enigma. Checkpoints restauram as barricadas e reativam apenas canhões ainda necessários.
- `breach_walls` contém `rect` ([x,y,w,h] em tiles), `cannon` (índice em `enemies`), `bait` ([x_min,x_max] em tiles) e `label`. Projéteis guardam `source_id`; a primeira colisão do raio decide se a parede recebe o impacto, evitando atravessar terreno. A destruição usa efeitos visuais, não simulação de destroços.
- Checagens geométricas em JavaScript: sustentação, faixas de atração, percurso da bala e compatibilidade com os objetivos. Smoke test de colisão real e restauração acrescentado, mas ainda não executado no Godot.

## Mudanças 0.19 — mecanismos combinados e escolha de rota

- 6-2: fase sem inimigos, com nove plataformas que desmoronam sob o peso do robô e três abismos de lava. Um contrapeso na margem do segundo abismo energiza um guincho; a ponte suspensa desce e cria uma rota superior estável. A rota inferior permanece disponível, mesmo sem acionar o contrapeso. O segundo checkpoint foi adicionado após essa travessia.
- O campo opcional `required:false` permite que placas forneçam vantagens ou caminhos sem bloquear a saída. Uma placa pode não ter `door`; `requires_plate` nas pontes referencia o índice em `puzzles`. As posições, a placa e o movimento do guincho usam os snapshots existentes. Os enigmas obrigatórios das fases anteriores permanecem obrigatórios.
- Mantidos os cristais, moedas, sala secreta, terreno e lava. Checagem geométrica dos dois percursos realizada; smoke test de interação e restauração adicionado. Ainda falta executar no Godot e verificar o ritmo dos saltos sobre plataformas que cedem.

## Mudanças 0.20 — desmoronamentos em cadeia e correção elétrica

- 6-2: o contato do robô com uma plataforma dos grupos A ou B dispara uma sequência de três colapsos. Cada grupo tem intervalos próprios, rachaduras de aviso e uma contagem no HUD. Os pisos seguintes podem ceder mesmo sem contato, e a colisão é removida individualmente. Os grupos são independentes e os checkpoints recompõem os pisos e os temporizadores. A rota opcional do segundo abismo continua intacta; suas plataformas frágeis conservam o comportamento de peso.
- `collapse_groups` contém `spans` (índices em `fragile`, iniciando em zero), `times` (segundos desde a ativação) e `label`. Os intervalos são controlados por estados determinísticos; os fragmentos são visuais, não corpos físicos.
- O primeiro CI da v0.19 (run 49351588077) passou na validação estática, importou o Godot 4.3 e instanciou todas as 30 fases, mas falhou em dois testes de circuitos da Câmara das Faíscas. A v0.20 normaliza os índices numéricos vindos do JSON e compartilha o índice explícito entre dano, desenho e testes de circuito. O workflow existente deve verificar a correção e os novos colapsos.

## Mudanças 0.21 — impacto audiovisual e acessibilidade

- Dez efeitos sonoros originais sintetizados no próprio Godot: corrente, impacto, colapso, mecanismo, confirmação, água, coleta, dano, salto e disparo. Não há pacote de áudio externo nem música; o PCM mono é gerado sob demanda e armazenado em cache. Cinco vozes posicionais reutilizáveis, volume moderado e alcance de 300 pixels.
- Impactos próximos acionam tremor curto (0,24 s, amplitude máxima de 3 pixels) e até 72 partículas de poeira ou fragmentos com cor contextual. A intensidade decai com a distância. Não há alteração da física, tempo de reação, sprites, mapas ou regras. Destroços não têm colisão.
- Alavancas, contrapesos, disparos, pontes, árvores, reservatórios, plataformas quebráveis, colapsos, guardiões, coleta e movimentos de Rocky emitem sinais específicos. Pausar, morrer ou mudar de área interrompe efeitos anteriores. O menu de pausa oferece controles independentes de som e tremor, persistidos na seção `feedback` do save existente, sem alterar os registros de progresso.
- CI da v0.20 (49353090832) aprovado. Smoke test da v0.21 inclui geração e cache dos dez sons, limites de partículas, decaimento e alcance do tremor, reset e persistência das opções. A audição real e o balanceamento visual precisam de teste humano. Resultado do CI da v0.21 pendente no momento deste commit.

## Mudanças 0.22 — segredos ambientais

- 2-3, Arquivo do Templo: três símbolos gravados em pedestais. Observe os desenhos acima da entrada e use a corrente na ordem indicada. Um golpe só ativa um símbolo; errar reinicia a sequência, sem penalidade de vida. O progresso parcial fica no checkpoint.
- 3-3, Mirante Esquecido: a porta se conecta por um cabo à ponte B. Soltar as duas travas e esperar a ponte apoiar revela a passagem, mesmo que Rocky use os anéis para atravessar.
- 6-2, Câmara de Basalto: o contrapeso opcional energiza o mecanismo da porta além do guincho. As outras nove entradas continuam reveladas por painéis rachados. As doze salas, recompensas, moedas, cristais, geometria e requisitos de campanha permanecem. Nenhum segredo é obrigatório para concluir o mapa.
- `bonus.unlock` aceita `symbols` (`nodes`, `order`), `bridge` (`index`) e `plate` (`index`); sem esse campo, preserva a interação original. Os índices são inteiros normalizados. O HUD prioriza a mensagem da passagem, evitando sobreposição de dicas. Smoke test ampliado para impedir revelação direta, repetição de golpe, sequência incorreta, dependência da ponte e restauração do checkpoint. CI da v0.21 aprovado (49356753229); v0.22 sujeita à nova validação.

## Mudanças 0.23 — seleção de fases sem mapa-múndi

- Removido o antigo script de navegação animada. A interface mostra uma região por vez, cinco fases, estado de bloqueio/conclusão, cristais, detalhes do registro, baús e saldo. Botões nativos substituem o desenho manual e os cliques por coordenadas.
- Continuar campanha e Próxima fase entram diretamente na primeira fase incompleta acessível; fases concluídas podem ser rejogadas. Os requisitos ramificados da campanha, a oficina, as configurações e o arquivo de progresso permanecem intactos. A seleção de regiões não desbloqueia níveis.
- Alteração limitada à interface; os 30 mapas, protagonista e demais artes não foram substituídos. Os recursos gráficos antigos do mapa ficaram como referências sem uso. A reformulação para Hero Knight/High Forest será uma etapa distinta.
- CI da v0.22 aprovado (49358259841). Testes da nova seleção adicionados, incluindo bloqueios, avanço, retorno e campanha concluída. Resultado da v0.23 pendente.

## Mudanças 0.24 — primeira migração para fantasia medieval

- Hero Knight: três ataques em sequência, defesa frontal com resistência e esquiva. K/Ctrl defende; L/Shift esquiva. No controle, RB defende e clique no analógico direito esquiva. O golpe de energia conserva o alcance e a linha de visão dos enigmas; C/F conserva o gancho. Ataques e colisões ambientais não mudam. Defesa e esquiva não protegem de lava, afogamento ou espinhos. Salto e queda têm poses próprias; a natação reutiliza uma pose aérea, porque não veio no pacote.
- High Forest: novo terreno de grama e pedra, plataformas de madeira, céu, árvores, arbustos, rochas e decoração nos cinco mapas da floresta. Javali substitui a cobra, caracol tem janela de defesa e recuperação, abelha substitui aves/morcegos. Canhões, chefe, objetos e efeitos ainda precisam de nova arte; outras regiões aguardam migração. Nenhum JSON de fase, save ou requisito foi alterado.
- Instalação local: extraia o pacote de arte v0.24 entregue ao usuário na raiz do projeto (ao lado de project.godot). Deve criar assets/fantasy/ com knight.png, forest_tiles.png, forest_sky.png, forest_props.png e forest_mobs.png. Abra o editor para importar. Se faltarem os arquivos, o jogo usa a arte anterior. Os arquivos originais de Sven Thole e Anokolisa não foram publicados no GitHub. A pasta é ignorada pelo Git devido às licenças de redistribuição; use apenas os pacotes legitimamente obtidos. Créditos: Hero Knight — Sven Thole; Legacy Fantasy High Forest — Anokolisa.
- CI testa a migração usando texturas sintéticas quando os recursos licenciados não estão presentes; isso verifica as regras e a seleção de sprites, não a qualidade visual dos arquivos locais. A validação da v0.23 passou (49364966796).

## Mudanças 0.25 — poções e bônus ambientais

- Doze poções posicionadas manualmente nas cinco fases da floresta. Força: dano 2 durante 12 s; Proteção: absorve um golpe de combate em até 14 s; Agilidade: velocidade horizontal terrestre +25% durante 8 s; Cura: +1 vida, sem consumir se a vida estiver cheia. As quatro possuem frascos originais em pixel art desenhados por código e símbolos distintos. Efeitos funcionam no cavaleiro e no fallback do robô.
- Coleta por contato, barras de tempo no HUD, sinais sonoros e partículas. Recoletar a mesma categoria atualiza sua duração, sem acumular multiplicadores. A proteção não absorve espinhos, afogamento, serra, eletricidade ou lava; defesa manual/esquiva têm prioridade, e o módulo de escudo mantém sua regra independente. Força aumenta o dano em guardiões somente nas janelas de vulnerabilidade existentes. Não muda alcance, altura do salto nem requisitos de enigmas. Agilidade não afeta natação, gancho ou velocidade da esquiva.
- Os temporizadores só avançam durante o jogo ativo. Entrar/sair de sala bônus conserva o tempo restante. Checkpoint preserva poções já coletadas, mas uma morte apaga os bônus; poções posteriores ao checkpoint reaparecem para a nova tentativa. Nenhum bônus é salvo na campanha ou rende moedas permanentes. Campo JSON `potions` contém [x,y,tipo], com y no chão/plataforma.
- CI da v0.24 aprovado (49367072753). Smoke test verifica coleta, cura, duração, dano, velocidade, proteção de um único golpe, perigos ambientais, restauração e portais. Os sprites licenciados da v0.24 permanecem locais e compatíveis. Nova validação da v0.25 pendente; o balanceamento em partida real precisa de avaliação.

## Mudanças 0.26 — combate com intenção e defesa perfeita

- Os cinco níveis da floresta usam três perfis de combate independentemente de os PNGs licenciados estarem instalados. Javali (2 moedas): avisa por 0,48 s, investe e recupera; Caracol (2 moedas, 2 pontos de vida): fecha a concha e, se golpeado, bloqueia e prepara contra-investida com aviso de 0,40 s; Abelha (1 moeda): marca uma trajetória limitada, avisa por 0,46 s, mergulha e retorna. Os perfis reaproveitam as animações locais quando disponíveis. Com o fallback, os sprites antigos representam as mesmas regras.
- A patrulha e a recuperação não causam dano de contato nesses três perfis. Cada investida ou mergulho pode atingir apenas uma vez; a checagem de segmento e linha de visão evita atravessar obstáculos. A abelha não persegue o alvo depois de marcar o mergulho. Canhões, guardiões e inimigos das outras regiões mantêm seus comportamentos. Não há dano ao pisar sobre inimigos.
- Hero Knight: iniciar a defesa até 0,18 s antes do impacto frontal consome menos resistência (0,12 em vez de 0,34) e abre 1 s para iniciar um contra-ataque de dano 2. O ataque dourado consome a oportunidade; não acumula com a poção de força. Bloqueios interrompem ataques das novas criaturas, e a defesa perfeita deixa uma abertura de 1,6 s. Escudo comum, esquiva e poções mantêm as regras anteriores. Indicador no HUD e aviso visual de ataque/recuperação.
- Recompensas são creditadas diretamente, uma vez por inimigo derrotado; a morte antes de um checkpoint restaura tanto criaturas quanto moedas, sem duplicar pagamento. Nenhum mapa, save, segredo ou pacote de arte foi alterado. A versão 0.25 passou no CI (49377376211); novos testes de estados, defesa, dano e recompensas adicionados. Balanceamento e arte real ainda exigem uma partida.

## Mudanças 0.27 — controles para celular

- Camada multitouch em tela cheia com coordenadas de referência 480×270: direcional com arrasto e diagonais, ataque/salto/defesa/esquiva à direita, gancho e interação contextuais, item de oficina e pausa. Cada dedo possui identidade própria, com união de ações para impedir que soltar um dedo solte outro. A movimentação, natação, contrapesos, combate, gancho e passagem secreta usam as mesmas regras físicas do PC. Teclado e controle continuam ativos, e o mouse pode testar o layout no computador.
- Ações virtuais `touch_*` são independentes das ações físicas. Toques cancelados, mudança de fase, morte/checkpoint, pausa, perda de foco e troca de tela liberam os comandos virtuais. O toque que abre a pausa é processado ao soltar, evitando clicar também no menu seguinte. Menus usam os botões nativos com emulação de mouse; partidas desativam essa emulação. Orientação horizontal; proporção de tela preservada. Configuração `input/touch_mode` no save existente: automático, ligado ou desligado.
- Dicas de fase, eventos e segredos são quebradas em linhas na área central inferior, sem cobrir os botões. Barra de guardião deslocada na interface de toque. Nenhum mapa, arte licenciada, save de progresso ou regra de combate foi substituído.
- CI do último ajuste 0.26 aprovado (49378405000). Testes sintéticos adicionados para três dedos, diagonais, mudança de direção, dois dedos na mesma ação, teclado junto ao toque, cancelamento, coordenadas de viewport, pausa, persistência e reset. Não é um teste físico em Android nem uma exportação APK. Novo CI pendente.

## Mudanças 0.28 — arte complementar da floresta

- Três atlases SVG originais editáveis (80 células, incluindo estados estáticos repetidos), importados como texturas pelo Godot: ícones, objetos e Guardião do Bosque. Moedas, cristais, chaves, corações, espinhos, molas, caixas, contrapesos, baús, estandartes, portas e grades recebem a paleta medieval; os lançadores passam a ter aparência de bestas fixas e disparam virotes. O chefe recebe visual de urso de pedra encantado, com musgo e runa, e quatro animações. Os pontos de colisão, velocidade de disparo, vida e regras permanecem intactos.
- Os novos recursos da floresta estão no GitHub, inclusive na cópia sem os pacotes locais licenciados. Não é preciso substituir o ZIP de arte v0.24. As demais regiões ainda conservam parte da direção artística anterior; não foi feita uma troca completa de todos os biomas.
- CI da v0.27 aprovado (49381937469). Validação da v0.28 verifica dimensões, células não vazias após importação, seleção de atlas, perfil do chefe e regressão das 30 fases. Teste visual com o Hero Knight/High Forest reais ainda necessário.

## Mudanças 0.29 — deserto medieval

- As cinco fases do deserto (2-1 a 2-5) passam a usar seis atlases originais SVG de pixel art. O chão natural de arenito e a alvenaria do templo/pirâmide têm variantes próprias, inclusive plataformas móveis e frágeis. Areia movediça tem nova superfície animada, e o fundo possui duas camadas de paralaxe com dunas e colunas distantes. Cinco ruínas (arco, colunata, pirâmide, obelisco, muralha) e três decorações (rochas, palmeira e vegetação rasteira) usam os pontos já existentes, sem colisões adicionais.
- As caixas, baús, estandartes, portas, armadilhas e ícones medievais da v0.28 são compartilhados com o deserto. Serpente, ave e ídolo de arenito substituem os sprites antigos; o Guardião do Selo recebe uma aparência de sentinela de pedra com runas e quatro animações. O tipo interno `desert_cactus` continua por compatibilidade com a lógica e os testes; sua rajada continua a mesma e é exibida como virotes. As cinco fases, a IA, os danos e as regras de combate não mudam. As outras quatro regiões continuam na arte anterior.
- Novos recursos diretamente no GitHub, sem reinstalar o pacote licenciado v0.24. A versão 0.28 passou no CI (49382901027). Testes da v0.29 verificam importação, conteúdo das células, variantes dos pisos, seleção dos sprites, colisões das plataformas, chefe e campanha. A qualidade visual ainda depende de avaliação em jogo.

## Revisão visual das 30 fases (v0.34)

Os objetos interativos medievais são compartilhados pelas seis regiões, preservando os sprites regionais dos canhões. As ruínas submersas recebem uma tonalidade aquática. A rotina de revisão visual usa o jogo real, com um salvamento temporário e três enquadramentos por fase (início, meio e final). O início inclui HUD; os outros dois não simulam uma partida concluída. No GitHub Actions, o artefato `rocky-visual-review` contém 90 capturas e um `index.html` para comparação. Localmente, execute `godot --path . --script res://tools/capture_stages.gd` com renderização habilitada, não em modo headless. A avaliação artística humana permanece necessária.

## Revisão visual v0.35

A galeria de 90 capturas da v0.34 foi inspecionada. Foram observadas silhuetas repetidas nas montanhas e nos vulcões, vigas horizontais de fundo que confundiam a leitura dos abismos nas minas e pouca profundidade nos ambientes aquáticos. Os quatro fundos foram redesenhados, com diferentes enquadramentos e tonalidades por fase. Silhuetas submersas são recortadas ao volume de água existente. Nenhuma fase, colisão, inimigo ou regra de combate foi modificada. Os novos resultados ainda precisam ser comparados na galeria da v0.35.

## Terrenos contínuos — v0.36

O atlas original `assets/medieval/ground_strata.svg` possui 12 materiais de 128×64 (natural e alvenaria para cada região). A camada superficial de 16 pixels permanece no tileset existente; o interior de terrenos espessos usa textura contínua alinhada ao mundo e recortada ao terreno e à câmera. Plataformas de uma célula, pontes frágeis, colisões e os mapas permanecem iguais. Quando o pacote de floresta local está disponível, seus gráficos são mantidos integralmente; sem ele, a floresta usa o novo material original. A revisão visual precisa ser conferida nas novas capturas.

## Plataformas e mecanismos — v0.37

Três novos atlas SVG editáveis: 48 células de plataformas móveis e frágeis (seis regiões, peças de extremidade, meio e peça única), quatro sprites de dispositivos mecânicos e um conjunto para a árvore que se transforma em ponte. Os destroços reutilizam o material quebradiço; os elevadores e pontes suspensas usam o acabamento regional e uma luz indicadora de estado. Engrenagens, alavancas e carrinhos recebem sprites próprios. A física, as regras de ativação, os tempos e as colisões existentes são preservados. A galeria automatizada deve ser comparada com a versão anterior.

## Animação do protagonista — v0.38

Controlador visual compartilhado pelo personagem antigo e pelo Hero Knight local: fases de subida, ápice e queda com histerese, cadência de corrida ligada à velocidade, retomada de animações pausadas, poses distintas de natação e gancho, recuperação visual imediata após soltar o gancho, orientação imediata ao atacar, e reset visual no checkpoint. As animações de ataque não recebem ajuste de velocidade e mantêm os quadros de contato originais. Não há novos sprites de natação ou salto do personagem antigo nesta atualização; os movimentos usam poses existentes. Os arquivos licenciados permanecem locais. A física e os tempos de combate não foram modificados intencionalmente. Os testes de regressão cobrem o caminho legado e o Hero Knight com atlas sintético; a qualidade visual com o atlas real ainda deve ser conferida.

## Sensação de combate — v0.39

Dois novos atlas SVG originais: nove quadros de varredura da espada (três sequências) e 24 quadros de contato para acerto, golpe forte, bloqueio, defesa perfeita, esquiva e dano recebido. Os números mostram dano efetivamente retirado dos inimigos e guardiões. Golpes no vazio não geram efeitos de contato. O guardião oferece resposta visual quando protegido, sem consumir a identificação de golpe usada pela lógica de dano. O áudio utiliza síntese local e as opções existentes de som e tremor. O limite de 24 efeitos simultâneos e a limpeza de checkpoint evitam acumulação. Alcance, tempos e quadros ativos originais permanecem iguais. A qualidade da animação e do áudio precisa de verificação em jogo.

## Controles e responsividade — v0.40

Pulos e ataques recebem uma janela de entrada de 160 ms, sem repetição automática. Soltar o pulo antes de consumir a entrada gera um salto curto; a tolerância de 110 ms após sair de uma borda, velocidade máxima de 115 px/s, impulso de salto de -258 px/s e gravidade de 540 px/s² permanecem. Ataques antecipados aguardam o fim da recuperação e não interrompem o golpe em curso. Uma esquiva rejeitada não muda mais a direção do ataque. Em chão comum, aceleração passa de 1000 para 1300 px/s², frenagem/reversão para 1600 px/s²; gelo, ar, areia e aceleração da esquiva mantêm o comportamento anterior. Natação não deixa salto enfileirado ao sair da água. Pausa, perda de foco, gancho, dano e checkpoints limpam entradas pendentes. Testes de regressão cobrem ambos os modos de protagonista e os controles virtuais. A sensação de movimento e a viabilidade das rotas precisam de avaliação manual; não foram alterados os mapas.

## Leitura dos desafios ambientais — v0.41

Armadilhas periódicas usam os mesmos limiares para dano, sinalização e contagem regressiva: preparação a partir de 40% do ciclo, dano a partir de 62%, e desativação integral pelos circuitos. Uma barra junto a cada armadilha e uma dica de proximidade mostram a janela disponível. Armadilhas de queda têm origem visível antes da ativação e marca de impacto/contagem durante o aviso. Perseguições indicam a distância até a saída e a fronteira segura quando entra na câmera. Avisos de perseguição, colapso e armadilhas têm prioridade sobre dicas secundárias; comandos de ataque nas dicas móveis usam o nome do botão. Não foram modificados os mapas, a velocidade de perseguição, os tempos das armadilhas ou seus danos. É necessário testar o ritmo das fases em partidas completas.

## Pontes de cipós — v0.42

Copas Suspensas recebeu duas pequenas passagens alternativas e Vale dos Espinhos recebeu uma terceira. Ataque a amarra marcada para baixar uma ponte de madeira em 1,15 s; a prancha abre durante a descida e só ganha colisão unidirecional ao ficar estável. O mecanismo não é um requisito de vitória e não substitui as rotas existentes. As pontes concluídas são preservadas no checkpoint, enquanto descidas incompletas voltam ao estado amarrado. A arte das amarras é original e editável. Os mapas preservam os terrenos, inimigos e objetivos anteriores; novos testes verificam volumes livres, posição dos nós, colisões, transições e restauração. A experiência das novas travessias ainda precisa de teste jogável.

## Passagens de arenito — v0.43

Deserto dos Ventos e Dunas Instáveis receberam três placas de pressão opcionais que elevam cinco plataformas de arenito acima da areia movediça. É preciso permanecer com os pés no chão sobre a placa por 0,60 s. As pedras emergem em sequência e cada uma ganha colisão unidirecional apenas quando está estável. As travessias concluídas ficam registradas no checkpoint; uma ativação incompleta é reiniciada. Os terrenos, objetivos, inimigos e rotas anteriores continuam intactos. Novo atlas editável de 64×48 e testes de geometria, ativação, colisão e checkpoint. O tempo e a dificuldade das novas travessias precisam de partida real.

## Correção v0.43.1

A validação da v0.43 detectou dez falhas encadeadas no mecanismo de duas pedras da fase Dunas Instáveis. A normalização do tempo de subida podia ficar ligeiramente abaixo de 1 mesmo com o relógio já no limite. O término agora compara o relógio diretamente com o mesmo prazo calculado para limitar e restaurar a animação. Os testes verificam o instante imediatamente anterior, o prazo final, a colisão e a restauração. Nenhum mapa foi alterado.

## Molas congeladas — v0.44

Lago Congelado recebeu duas molas presas no gelo; Descida da Geada recebeu uma terceira. Dois golpes distintos, com alcance e linha de visão normais, liberam cada dispositivo. O gelo é uma camada interativa não sólida, de modo que nenhum caminho original é bloqueado. As molas liberadas reutilizam o impulso e o intervalo das molas normais, com sinalização própria. Rachaduras e dispositivos liberados são restaurados pelo checkpoint. Novo atlas original editável de 72×24 e testes de posição, ataques, impulso e restauração. As rotas antigas e os inimigos permanecem intactos. Ainda é necessário conferir a experiência das travessias em jogo.

## Correntes submersas — v0.45

Ruínas Submersas e Gruta do Mergulho recebem válvulas que liberam correntes ascendentes; Canais do Relógio recebe uma corrente horizontal de auxílio à travessia. Ataque a válvula debaixo d'água para abrir o fluxo. A força de até 55 px/s é incorporada à velocidade-alvo da natação, com transição gradual de 12 px nas bordas e possibilidade de nadar contra ela. Setas animadas indicam a direção, restritas ao volume de água. Válvulas abertas são preservadas no checkpoint. As correntes não alteram o volume dos reservatórios, o oxigênio, a duração da fase, o combate ou as condições de vitória. Os caminhos anteriores ficam intactos. Novo atlas de válvulas de 64×32 e testes de ativação, limites, direção, força, ausência de água, oposição e restauração. Ainda é necessário testar o ritmo e a qualidade visual em jogo.

## Vagonetes de mineração — v0.46

Câmara das Faíscas recebeu dois vagonetes opcionais; Central de Segurança recebeu um terceiro. O botão USAR (V/LB) chama o carrinho quando o jogador está sobre a estação oposta. Depois de embarcar, o mesmo botão inicia a travessia; o carrinho para na próxima estação. O piso é um AnimatableBody2D com colisão unidirecional, usando transporte nativo do personagem, sem teletransporte ou bloqueio dos controles. A viagem não pode ser revertida em movimento. O checkpoint registra a última estação concluída; uma viagem incompleta retorna à estação de partida. Novo atlas original de 56×24 e trilhos sinalizados. As rotas, inimigos e condições de vitória existentes não foram removidos. Testes verificam geometria, chamada, transporte, parada, checkpoint e uma travessia física no Godot. A jogabilidade e a nova validação ainda precisam ser confirmadas.

## Correção v0.46.1

A v0.46 passou na validação estática e na importação, mas falhou no pouso do protagonista sobre o vagonete após a restauração, impedindo o teste de travessia física. Os vagonetes agora usam uma única fonte de atualização de transformações no passo de física, e a restauração reconstrói o corpo na estação salva, descartando o alvo e a velocidade física da viagem anterior. O teste verifica o corpo real por consulta física antes do pouso e exige transporte com o personagem apoiado, sem reposicioná-lo durante a viagem, em ambos os sentidos. Os trilhos e os mapas permanecem intactos. A correção requer uma nova execução do Godot para confirmação.

## Jatos de vapor — v0.47

Rios de Lava recebeu um jato e Torres da Fortaleza recebeu dois. Aproxime-se da válvula no chão e pressione USAR (V/LB) para abrir ou fechar o fluxo. A cada ciclo de 3,6 s há 0,9 s de pressurização, 1,1 s de emissão e 1,6 s de recuperação. Somente o jato ativo impulsiona o protagonista apoiado no bocal, usando o mesmo impulso vertical e intervalo das molas. Barras de tempo, vapor animado e indicadores de válvula mostram o estado. O checkpoint preserva válvulas abertas, reiniciando o aviso antes de emitir vapor. Não altera lava, inimigos, objetivos nem rotas antigas. Atlas original editável de 128×96, validação geométrica e testes de ciclos, comandos, impulso, restauração e salto físico até uma plataforma real. A nova versão requer confirmação dos testes e avaliação em partidas completas.

## Auditoria inicial de dificuldade — v0.48

Sete checkpoints adicionais em fases com trechos de pelo menos 50 blocos (incluindo Gruta do Mergulho, antes sem checkpoint). Nenhum checkpoint anterior foi removido. Canais do Relógio mantém 45 s e nenhuma interrupção. A distância máxima horizontal entre pontos de controle fica abaixo de 50 blocos nas outras 29 fases. O botão USAR dos controles virtuais também aparece em fases com vagonetes ou válvulas de vapor, mesmo sem salas secretas. Consulte `docs/campaign-audit-v048.md` para os 30 mapas e a metodologia. São indicadores geométricos, não resultados de partidas completas. Permanecem as três tentativas, regras de combate, objetivos e física. Novos testes cobrem ativação, restauração e botão virtual.

## Balanceamento aquático — v0.49

Três novas bolsas de ar em Ruínas Submersas e duas em Gruta do Mergulho. A reserva permanece em 12 segundos, com as taxas anteriores de consumo e recuperação. As bolsas são identificadas por AR e a interface mostra uma barra de reserva, aviso de oxigênio baixo, aviso crítico, recuperação e a chave quando aplicável. Mantidos os 45 segundos de Canais do Relógio e todos os objetivos, inimigos e volumes de água. A auditoria aproximada das cinco fases pode ser reproduzida com `python tools/audit_oxygen.py`; detalhes em `docs/aquatic-audit-v049.md`. O teste geométrico não substitui uma partida completa.

## Balanceamento dos guardiões — v0.50

Cada um dos seis guardiões recebe tempos próprios de aviso e recuperação. Os confrontos iniciais são mais tolerantes; o Predador da Maré tem uma janela adequada à natação e o guardião final conserva os tempos anteriores. O corpo do guardião não causa dano por contato durante a recuperação, mas os projéteis continuam perigosos. Avisos específicos, linhas nas alturas de disparo e contagem regressiva indicam o momento de desviar ou atacar. HP, quantidade de projéteis, padrões de ataque, arenas e objetivos foram preservados. Consulte `docs/guardian-audit-v050.md`. Os testes ampliados exercitam os estados normais/enfurecidos e a resolução de contato e golpe, mas ainda precisam de confirmação no motor e de partidas humanas.

## Otimização gráfica — v0.51

Os laços de terreno, água e espinhos passam a selecionar apenas células próximas à câmera, com margem de 32 px. Elementos gráficos distantes deixam de enviar comandos de desenho, sem modificar a simulação, o conteúdo ou a resolução. As 90 capturas do GitHub agora incluem contadores comparáveis de trabalho de renderização e um resumo JSON. Consulte `docs/render-audit-v051.md`. As contagens não equivalem a ganho de FPS e o desempenho em Android precisa ser medido em um aparelho real.

## Otimização de processamento — v0.52

Moedas, cristais, chaves e caixas passam a usar uma grade espacial de 64 px para consultas de proximidade; a sequência de coleta, o raio real, o alcance, colisões e checkpoints foram preservados. Plataformas móveis reaproveitam comandos de desenho até uma mudança visual; inimigos sem desenho próprio não pedem redesenho vazio. As patrulhas e demais estados continuam sendo atualizados a cada passo físico. A nova regressão compara a consulta com a busca exaustiva em todas as fases e registra os contadores. Veja `docs/processing-audit-v052.md` para os resultados gráficos da v0.51 e a metodologia da nova auditoria. O desempenho em telefone real permanece a medir.

## Correção de auditoria — v0.52.1

A execução 49588667661 falhou, e o endpoint de logs retornou BlobNotFound. A inspeção encontrou uma expectativa incorreta na regressão de coordenadas negativas: -64 e -0,5 pertencem à mesma célula. Corrigido o teste, com separação explícita entre candidatos e filtro exato. Uma reprodução independente da consulta nos 30 mapas comparou 2.401 posições, sem divergências: 51.188 -> 3.239 candidatos a itens e 5.040 -> 303 candidatos a caixas. O script `tools/audit_interactions.py` permite repetir a auditoria. A validação do motor ainda precisa ser confirmada; não foi possível identificar todos os motivos da falha anterior. Os logs das próximas validações também serão preservados como artefato, quando disponíveis, mesmo em caso de falha. Nenhuma mecânica ou mapa foi alterado nesta correção.

## Diagnóstico experimental — v0.53

Disponível na branch `development/android-diagnostics`, sem alterar a main enquanto a validação da v0.52.1 estiver inconclusiva. O menu de pausa oferece um diagnóstico opcional de FPS, duração de quadros, memória do motor, processamento, física e chamadas de desenho; a coleta é local e desativada por padrão. Salve o relatório JSON pelo menu de pausa ou resultado de fase. Consulte `docs/android-diagnostics-v053.md` para a metodologia e limitações. O painel não altera as regras ou os saves da campanha.

## Validação local independente do CI

Enquanto o GitHub Actions não fornece os logs de falha, a branch experimental inclui `validar-local.bat` e `tools/validate_local.py`. Rode `validar-local.bat --static-only` para a análise estática, ou informe o executável do Godot 4.3 com `--godot` para rodar os testes no motor. A opção `--visual` inclui as 90 capturas. Os logs ficam em `.validation/`. Quatro testes unitários do executor passaram em Linux; a execução completa do jogo e do BAT em Windows ainda precisa ser confirmada. Consulte `docs/local-validation.md`.

## Pacote Android experimental — v0.54

A branch experimental recebeu o preset Android Teste e o comando `android-teste.bat build`, que exige validação completa, exportação debug, conferência dos 30 mapas e assinatura. O comando `android-teste.bat report` recupera o diagnóstico local do APK debug via ADB. Veja `docs/android-test-v054.md` para requisitos, logs e checklist. O pacote usa identificador provisório separado da futura publicação, sem chaves no repositório. Ainda não foi gerado ou instalado um APK real; o GitHub Actions continua sem logs e a main permanece intacta.

## Revisão Android experimental — v0.54.1

O comando `android-teste.bat verify --apk <arquivo>` confere o APK existente, incluindo assinatura e manifesto. O comando `android-teste.bat device --apk <arquivo>` verifica, instala/atualiza e abre apenas o pacote de teste no dispositivo autorizado, sem apagar dados. Confere a permanência do processo e o acesso ao relatório privado. Cinco novos testes unitários de verificação e sequência de instalação simulada passaram; não houve teste em telefone real. Consulte `docs/android-test-v054.md` para instruções. A main não foi modificada.

## Sandbox de testes — v0.55 experimental

O menu do APK debug com a feature `rocky_test` permite abrir diretamente qualquer uma das 30 fases, incluindo os seis guardiões. A sessão temporária não altera o arquivo de campanha e restaura o progresso, oficina e configurações anteriores ao sair. O diagnóstico é ativado inicialmente. A versão release não oferece esse modo. Consulte `docs/test-sandbox-v055.md`. A verificação de manifesto e abertura pelo ADB da v0.54.1 foi preservada. O teste de isolamento foi adicionado, mas a validação no Godot e a exportação real ainda estão pendentes; a main permanece intacta.

## Correção v0.55.1 — exportador Android

A revisão encontrou uma corrupção real em tools/android_test.py, com código duplicado dentro de expressões regulares e uma segunda implementação de build. O arquivo foi reconstruído, preservando os comandos build, verify, device e report, a assinatura e a inspeção do manifesto. A versão do projeto é 0.55.1, code 57. O executor rejeita configurações de versão ausentes ou ambíguas, impede a exportação após falha no smoke test e coloca pacotes com manifesto inválido em quarentena (.unverified). Seis testes novos exercitam a entrada Python, versão, fluxo de build, rejeição, quarentena e verificação sem instalação. A validação local Python dos 19 testes passou; as ferramentas de exportação e os APKs nesses testes são simulados. O Godot e o SDK não estão disponíveis neste ambiente, portanto o motor, APK real e Android físico continuam pendentes. Nenhuma mecânica ou save de campanha foi alterado.

## Proteção de campanha — v0.56 experimental

A gravação usa um arquivo temporário verificado, mantém a geração anterior em `.bak` e recupera automaticamente a cópia válida se o principal estiver ilegível. O formato antigo é preservado, assim como a transação de compra da oficina. O modo de teste continua sem escrever os saves. Consulte `docs/campaign-save-v056.md`. As novas regressões no motor aguardam confirmação; a branch principal permanece intacta.

## Recuperação de salvamento — v0.56.1 experimental

Uma falha de escrita agora oferece **Tentar salvar** no resultado, na pausa e no menu. O progresso permanece em memória enquanto a sessão estiver aberta. Compras revertidas não geram cobrança pendente, e o sandbox permanece isolado. Consulte `docs/campaign-save-v056.md`. A regressão no Godot ainda aguarda confirmação; a main não foi alterada.

## Correção de salvamento — v0.56.2 experimental

A verificação do save passa a comparar os bytes UTF-8 serializados e a validar a estrutura relida, evitando falsos erros quando o Godot arredonda tempos fracionários no ConfigFile. O backup, formato existente e regras da campanha permanecem intactos. Veja `docs/campaign-save-v056.md`. Novas regressões do motor aguardam confirmação.

## Validação recuperada e integração da v0.56.2

A execução 49613035008 (segunda tentativa, job 152794163021) passou em 15/12/2026: 19 testes Python, 30 fases instanciadas com zero falhas, recuperação do save e modo de teste, auditoria de 2.401 consultas e captura visual sem falhas. A main foi avançada para o commit validado 51a01d761156d1b02481d4dfa158e6b13a3509af. Isso confirma os testes de execução no Godot 4.3 no Linux, não um playthrough completo ou teste físico Android.

### Primeira exportação automatizada Android

O workflow `Build Rocky Android test APK` usa o SDK 34 e OpenJDK 17, templates oficiais do Godot 4.3-stable e o executor `tools/android_test.py build`. A geração é condicionada aos testes, conferência dos arquivos, assinatura e manifesto do APK. O pacote aprovado será publicado como artefato privado `rocky-android-test` por 14 dias; os logs ficam separados. A assinatura é uma chave de debug descartável por execução, não uma chave de publicação. APKs de execuções diferentes podem não permitir atualização entre si; não desinstale uma versão com progresso importante. Nenhuma chave é publicada nos artefatos. O pacote é apenas para teste, sem upload à Play Store. A validação em aparelho físico continua pendente. O workflow usa apenas os assets presentes no checkout; não inclui os pacotes licenciados instalados localmente e ignorados pelo Git. A versão do jogo permanece 0.56.2 (code 60).

## Windows de teste

Adicionado preset Windows Teste e workflow `Build Rocky Windows test`: exportação portátil x64, dados PCK separados e verificação no Windows das 30 fases empacotadas. O artefato final `rocky-windows-x64-test` somente é disponibilizado após a aprovação. Veja `docs/windows-test.md`. A importação ETC2/ASTC foi habilitada para corrigir uma exigência do exportador Android 4.3; ainda depende da nova validação. O gameplay permanece na v0.56.2.

## v0.57 — controles de PC

A tela cheia sem exclusividade pode ser alternada com F11 ou pelos botões do menu de campanha e da pausa. Ao retornar, restaura o modo anterior de janela normal/maximizada; a resolução lógica de 480x270 e as proporções permanecem as mesmas. A escolha vale somente para a sessão, sem alteração do save. Os botões de tela são omitidos no Android e em execuções headless.

O analógico esquerdo usa as quatro direções assinadas, com zona morta 0.25, ligado às mesmas ações de movimento e natação já usadas pelo teclado, D-pad e toque. Start pausa/retoma e atua como Voltar nas telas de resultado/oficina; não substitui nenhuma ação de combate. F11 e Start são processados antes do foco dos controles. A instalação do InputMap é idempotente. Nenhuma fase, mapa, colisão, arte, velocidade máxima ou regra de progressão foi modificada.

A regressão automatizada verifica vínculos de direção, sinais opostos, zona morta, teclado, D-pad, instalação repetida e a transição real de pausa/retomada por evento Start. A abertura dos 30 mapas no pacote Windows continua obrigatória. O redimensionamento real em GPU e o funcionamento de um controle físico ainda precisam de teste manual.

A v0.56.2, commit 523f31c3e842ca28aa6411d00dda6a4a361bab4c, foi aprovada nas três execuções: validação 49616785763, Windows 49616785901 (30 fases no executável nativo headless), Android 49616785951 (APK assinado e manifesto verificado). Artefatos privados: Windows 16917475301 (30.450.473 bytes) e Android 16917965208 (48.331.140 bytes). A v0.57 permanece experimental até aprovação dos testes.

## v0.57.1 — integração definitiva da arte medieval

Os cinco PNGs preparados para a v0.24 foram incorporados ao Git, sem incluir os pacotes-fonte completos. Créditos em `assets/fantasy/CREDITOS.md`. O checkout passa a carregar o cavaleiro e a floresta reais; falta ou dimensão incorreta de qualquer atlas interrompe a inicialização e a validação, impedindo a publicação de um novo executável com o robô. O teste Windows verifica o cavaleiro em todas as fases e a floresta nas cinco primeiras. O teste de combate usa as texturas reais. O workflow Android passa a responder a alterações de assets na branch de desenvolvimento. As 30 fases, saves, colisões, regras de combate e demais recursos existentes permanecem intactos; o código histórico de fallback não foi removido nesta etapa. As notas anteriores sobre ZIP local descrevem versões antigas. A nova validação e os pacotes aguardam os resultados do CI.
