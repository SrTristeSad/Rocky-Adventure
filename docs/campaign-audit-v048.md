# Auditoria da campanha — v0.48

Indicador: maior diferença horizontal entre início, checkpoints existentes e saída, em blocos de 16 px. Não é tempo de conclusão, distância efetivamente percorrida, nem simulação de dificuldade. O limite de revisão de 50 blocos é um critério inicial para reduzir repetição após derrota; não é uma garantia de segurança ou de acessibilidade. Canais do Relógio mantém propositalmente o desafio cronometrado sem checkpoint.

| Fase | Antes (blocos) | Depois (blocos) | Observação |
|---|---:|---:|---|
| 1 — Bosque dos Saltos | 60 | 44 | Novo checkpoint |
| 2 — Copas Suspensas | 41 | 41 | Mantido |
| 3 — Vale dos Espinhos | 42 | 42 | Mantido |
| 4 — Trilha dos Canhões | 51 | 26 | Novo checkpoint |
| 5 — Portão da Floresta | 42 | 42 | Mantido |
| 6 — Deserto dos Ventos | 50 | 34 | Novo checkpoint |
| 7 — Dunas Instáveis | 47 | 47 | Mantido |
| 8 — Templo das Engrenagens | 51 | 35.25 | Novo checkpoint |
| 9 — Tempestade de Areia | 45 | 45 | Mantido |
| 10 — Pirâmide do Selo | 40 | 40 | Mantido |
| 11 — Picos de Vidro | 44 | 44 | Mantido |
| 12 — Lago Congelado | 49 | 49 | Mantido |
| 13 — Teleféricos do Pico | 46 | 46 | Mantido |
| 14 — Descida da Geada | 47 | 47 | Mantido |
| 15 — Bastião de Gelo | 47 | 47 | Mantido |
| 16 — Ruínas Submersas | 32 | 32 | Mantido |
| 17 — Ilhas da Maré | 26 | 26 | Mantido |
| 18 — Gruta do Mergulho | 86 | 45 | Novo checkpoint |
| 19 — Canais do Relógio | 82 | 82 | Desafio cronometrado preservado |
| 20 — Santuário da Corrente | 33 | 33 | Mantido |
| 21 — Mina dos Interruptores | 48 | 48 | Mantido |
| 22 — Poço das Elevatórias | 47 | 47 | Mantido |
| 23 — Câmara das Faíscas | 54 | 31.5 | Novo checkpoint |
| 24 — Túneis do Alarme | 47 | 47 | Mantido |
| 25 — Central de Segurança | 51 | 25.5 | Novo checkpoint |
| 26 — Rios de Lava | 41 | 41 | Mantido |
| 27 — Caldeira Desmoronando | 26 | 26 | Mantido |
| 28 — Torres da Fortaleza | 43 | 43 | Mantido |
| 29 — Última Linha de Defesa | 40 | 40 | Mantido |
| 30 — Forja do Guardião | 45 | 45 | Mantido |

## Novos pontos

| Fase | Maior trecho anterior | Maior trecho novo | Coordenadas do checkpoint |
|---|---:|---:|---|
| 1 — Bosque dos Saltos | 60 | 44 | 79, 14 |
| 4 — Trilha dos Canhões | 51 | 26 | 54, 13 |
| 6 — Deserto dos Ventos | 50 | 34 | 64.5, 12 |
| 8 — Templo das Engrenagens | 51 | 35.25 | 64.25, 17 |
| 18 — Gruta do Mergulho | 86 | 45 | 48, 11 |
| 23 — Câmara das Faíscas | 54 | 31.5 | 57.5, 15 |
| 25 — Central de Segurança | 51 | 25.5 | 53.5, 12 |

As verificações geométricas exigem apoio, espaço para o protagonista, ausência de sobreposição com armadilhas, e afastamento de patrulhas de mesma altura. A fase 18 recebe um checkpoint sobre o pilar central, fora da água. Os checkpoints originais, inimigos, objetivos, obstáculos, limites de tempo e três tentativas permanecem. As novas posições exigem teste manual em partidas reais, inclusive para avaliar projéteis e rotas alternativas.

## Compatibilidade Android

O botão USAR era condicionado à existência de sala secreta. Agora também aparece em fases com vagonetes ou válvulas de vapor, sem depender do pacote visual. Teste de toque verifica a disponibilidade e o acionamento em todas as 30 fases.

## Próximas auditorias

- Medir dificuldade por tempo efetivo, mortes e causa da falha, em vez de inferir apenas pela distância.
- Avaliar rotas, oxigênio e coleta de chaves nas fases aquáticas.
- Testar chefes e padrões de ataque com as duas versões visuais do protagonista.
- Validar interface, input e desempenho em Android real.
