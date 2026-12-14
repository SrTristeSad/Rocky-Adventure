# Arte complementar original — Rocky Adventure

Atlases SVG de pixel art desenhados para o projeto, sem dependência dos pacotes de terceiros. Editáveis, rasterizados pelo Godot na importação com filtro nearest. Paleta de pedra, madeira, ferro, ouro e musgo. A arte de Hero Knight e High Forest permanece no pacote local licenciado.

- `icons.svg`: 64×144, células 16×16, quatro colunas; linhas moeda, cristal, chave, coração, espinhos, mola, virote, cadeado, interruptor.
- `objects.svg`: 128×224, células 32×32, quatro colunas; linhas caixa, contrapeso, baú, estandarte, porta, grade, lançador de virotes. Algumas células repetem o estado estático.
- `guardian.svg`: 256×192, células 64×48, quatro colunas; linhas idle, move, charge, attack. Pés no fundo da célula; o Guardião do Bosque mantém seu alcance, arena, vida e padrões de ataque.

Os três arquivos contêm 80 células no total, incluindo estados repetidos. Não há novas colisões.

## Deserto (v0.29)

- `desert_tiles.svg` 80×144: 5 colunas de 16×16, 4 linhas naturais, 4 linhas de alvenaria e 1 de areia animada.
- `desert_ruins.svg` 640×112: 5 células 128×112, arco, colunata, pirâmide, obelisco e muralha.
- `desert_decor.svg` 144×64: 3 células 48×64, pedras, palmeira e arbusto.
- `desert_background.svg` 512×398: fundo 512×270 e camada próxima 512×128.
- `desert_mobs.svg` 128×128: 16 células 32×32, serpente, ave, ídolo e morte da serpente.
- `desert_sentinel.svg` 192×192: 16 células 48×48, idle, move, charge, attack.

A alvenaria é selecionada nas fases 2-3 e 2-5. A arte não altera os coliders nem os padrões de ataque.
