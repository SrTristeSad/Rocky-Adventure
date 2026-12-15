# Processamento — v0.52

## Resultado anterior (v0.51)
A execução 49585718145 validou 30 fases e 90 capturas. Contadores de iteração, não FPS:

| Categoria | Antes | Depois | Redução |
|---|---:|---:|---:|
| Colunas de terreno | 11121 | 3116 | 71,98% |
| Células de terreno | 3515 | 3116 | 11,35% |
| Superfície da água | 564 | 166 | 70,57% |
| Bolhas | 747 | 226 | 69,75% |
| Espinhos | 519 | 60 | 88,44% |

## Nova otimização
Uma grade de 64 px indexa os itens e caixas uma vez ao montar a fase. A consulta examina apenas células candidatas e ordena os índices originais para preservar a sequência de coleta e efeitos. O teste exato continua usando raio de 15 px; a verificação de alcance e linha de visão de golpes não mudou. O checkpoint restaura somente flags, mantendo os mesmos índices e posições. Caixas só são consultadas durante golpes ativos.

As plataformas AnimatableBody2D mantêm seus passos físicos e posições. Os comandos locais de desenho são recriados ao mudar o estado visual (luz, rachaduras, quebra ou restauração); os fragmentos animados continuam redesenhados. O desenho especial de inimigos depende do estado, com exceções para animação de recompensa e marca móvel de ataque. Golpes já contabilizados não repetem consultas de linha de visão do mesmo inimigo. Nenhuma IA é desligada por distância; patrulhas, armadilhas, projéteis, efeitos e timers permanecem ativos.

## Validação
O smoke test compara os candidatos com a busca exaustiva em posições de itens, bordas e terrenos de todas as 30 fases, verifica ordem, restauração de flags e estados gráficos. Registra o total de candidatos antes e depois; não é medição de tempo de CPU. A validação nova ainda precisa rodar; não há garantia de ganho de FPS em Android sem testes em aparelho.
