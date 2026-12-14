# Rocky Adventure — protótipo 0.5

Projeto Godot 4.3+ (GDScript, renderizador Compatibility). Protagonista: Ball and Chain Bot, com os sprites originais fornecidos.

## Executar
1. Extraia o ZIP em uma pasta.
2. Abra o Godot 4, clique em Importar e selecione `project.godot`.
3. Pressione F6 na cena Main ou F5 para executar o projeto.

## Controles
- A/D ou setas: mover; Espaço/Z: pular (segure para alcançar maior altura).
- W/S ou setas para cima/baixo: nadar. Espaço também faz subir.
- X/J: atacar com a corrente; R: reiniciar a fase; Esc: pausar.
- Controle: direcional, A para pular e X para atacar.
- Mapa: Q/E ou LB/RB alternam regiões; setas/WASD movem o robô nos caminhos, Enter/Espaço ou A entra na fase. Clique nas abas ou nos marcadores para navegar.

## Campanha — 30 fases, um objetivo

Ball and Chain Bot precisa atravessar seis regiões e recuperar o Núcleo de Energia, protegido pelo guardião da fortaleza vulcânica. Cada região tem cinco fases: a primeira libera dois caminhos; ambos precisam ser concluídos para liberar a quarta, que leva ao portão regional (ou ao guardião final). O portão da região anterior libera a primeira fase da próxima. Não é possível acessar a fase 30 antes de concluir o restante da campanha.

### Região 1 — Floresta
- 1-1: **Bosque dos Saltos** — Use a corrente, procure o caminho alto e cuidado com os saltos.
- 1-2: **Copas Suspensas** — Suba pelas copas; as molas vencem saltos altos.
- 1-3: **Vale dos Espinhos** — Salte sobre os espinhos; escolha a rota superior.
- 1-4: **Trilha dos Canhões** — Use as plataformas para escapar dos disparos.
- 1-5: **Portão da Floresta** — Derrote todos os guardas para liberar o portal.

### Região 2 — Deserto
- 2-1: **Deserto dos Ventos** — Observe as rajadas e os disparos dos cactos. A corrente bloqueia projéteis.
- 2-2: **Dunas Instáveis** — Use as pedras acima da areia movediça.
- 2-3: **Templo das Engrenagens** — Acione os botões nas galerias e desative a saída.
- 2-4: **Tempestade de Areia** — Chegue ao abrigo antes do tempo acabar.
- 2-5: **Pirâmide do Selo** — Recupere a chave no topo da pirâmide.

### Região 3 — Montanhas de Gelo
- 3-1: **Picos de Vidro** — Controle a inércia. As pontes frágeis duram pouco; os pinguins investem.
- 3-2: **Lago Congelado** — Não pare: o gelo fino quebra sob seus pés.
- 3-3: **Teleféricos do Pico** — Espere os teleféricos e use as molas para subir.
- 3-4: **Descida da Geada** — Desça com cuidado: gelo, velocidade e armadilhas.
- 3-5: **Bastião de Gelo** — Derrote os guardas e atravesse o bastião.

### Região 4 — Costa Submersa
- 4-1: **Ruínas Submersas** — A chave está no fundo. Desvie dos tubarões e volte à superfície para respirar.
- 4-2: **Ilhas da Maré** — Cruze três lagoas e suba nas ilhas para respirar.
- 4-3: **Gruta do Mergulho** — Busque a chave; bolhas verdes repõem oxigênio.
- 4-4: **Canais do Relógio** — Atravesse os canais antes de acabar o tempo.
- 4-5: **Santuário da Corrente** — Acione três botões nas ruínas para abrir o selo.

### Região 5 — Minas Abandonadas
- 5-1: **Mina dos Interruptores** — Acione os três interruptores com a corrente; atravesse as plataformas móveis.
- 5-2: **Poço das Elevatórias** — Use elevatórias para subir e depois descer ao túnel.
- 5-3: **Câmara das Faíscas** — Observe o aviso amarelo antes das descargas.
- 5-4: **Túneis do Alarme** — Fuja antes que o alarme feche o túnel.
- 5-5: **Central de Segurança** — Destrua os guardas e acione dois interruptores.

### Região 6 — Fortaleza Vulcânica
- 6-1: **Rios de Lava** — Use as ilhas e as plataformas sobre os rios de lava.
- 6-2: **Caldeira Desmoronando** — As pontes cedem; não fique parado sobre elas.
- 6-3: **Torres da Fortaleza** — Suba as torres e desative os três mecanismos.
- 6-4: **Última Linha de Defesa** — Elimine a defesa final para entrar na forja.
- 6-5: **Forja do Guardião** — Derrote o guardião e recupere o Núcleo de Energia.

Três cristais opcionais por fase (90 ao todo). Três tentativas por fase. A morte restaura coleta, caixas, inimigos, botões, chave e chefe ao estado do último checkpoint; o temporizador é reiniciado quando há limite de tempo. O novo save é `user://rocky_campaign.cfg`, separado do save antigo `user://rocky_progress.cfg`, que permanece intacto. A campanha começa do início, para que a expansão não seja desbloqueada por registros da versão de seis fases.

## Editar
`levels/01.json` até `30.json` são mapas com geometrias próprias. Todas as coordenadas são medidas em tiles de 16 pixels; os pontos de spawn e inimigos usam os pés como referência. `ground` contém retângulos `[x,y,largura,altura]`. Retângulos de altura 1 são plataformas unidirecionais. `moving` adiciona `[deslocamento_x,deslocamento_y,periodo_em_segundos]`; `enemies` usa `[x,y,limite_esquerdo,limite_direito,tipo]`; `wind` adiciona força horizontal. `coins`, `gems`, `checkpoints` e `switches` contêm pontos. `boss` usa `[x,y,limite_esquerdo,limite_direito]`.

Scripts separados em controlador do jogo, mundo, personagem, plataformas, inimigos, chefe e utilidades de arte. As fases são construídas na execução a partir dos JSONs, sem TileMap editável visualmente no editor. O mapa-múndi é um Control interativo com seis mapas regionais em `assets/ui/region_01.png` a `region_06.png`, regeneráveis por `tools/build_regions.py` (Pillow). A ilha da v0.4 permanece no projeto como referência. A arte é mantida como arquivos PNG e o robô inclui o fonte Aseprite.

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
