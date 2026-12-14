# Rocky Adventure — protótipo 0.3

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

## Fases
1. Bosque dos Saltos: pulos, inimigos e exploração.
2. Deserto dos Ventos: rajadas variáveis e areia movediça.
3. Picos de Vidro: baixa fricção e plataformas frágeis.
4. Ruínas Submersas: natação, oxigênio e chave.
5. Mina dos Interruptores: três botões acionados pela corrente e plataformas móveis.
6. Forja do Guardião: lava e urso guardião com ataques telegrafados e janela de vulnerabilidade. O robô é exclusivamente o protagonista.

Três cristais opcionais por fase. Progresso e recordes salvos localmente em `user://rocky_progress.cfg`. Moedas e objetivos encontrados permanecem após retorno ao checkpoint; R reinicia a fase completamente.

## Editar
`levels/01.json` até `06.json` são mapas artesanais. Todas as coordenadas são medidas em tiles de 16 pixels; os pontos de spawn e inimigos usam os pés como referência. `ground` contém retângulos `[x,y,largura,altura]`. Retângulos de altura 1 são plataformas unidirecionais. `moving` adiciona `[deslocamento_x,deslocamento_y,periodo_em_segundos]`; `enemies` usa `[x,y,limite_esquerdo,limite_direito,tipo]`; `wind` adiciona força horizontal. `coins`, `gems`, `checkpoints` e `switches` contêm pontos. `boss` usa `[x,y,limite_esquerdo,limite_direito]`.

Scripts separados em controlador do jogo, mundo, personagem, plataformas, inimigos, chefe e utilidades de arte. O mapa é construído na execução a partir dos JSONs, não possui TileMap editável visualmente no editor. A arte é mantida como arquivos PNG e o robô inclui o fonte Aseprite.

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
