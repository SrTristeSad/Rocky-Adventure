# Auditoria aquática — v0.49

Análise geométrica das fases 16–20 com grade de meio bloco, corpo de 14×24 px, cabeça a 12 px dos pés, água em nível cheio e velocidades axiais de natação existentes. A busca parte de células respiráveis até posições próximas de cada objetivo. O menor tempo estimado de retorno ao ar não mede o tempo de completar a fase: ignora inimigos, aceleração, correntes, combate e interações. Não demonstra que a campanha pode ser vencida.

| Fase | Objetivos aquáticos analisados | Maior estimativa anterior | Maior estimativa nova | Bolsas adicionais |
|---|---:|---:|---:|---:|
| 16 — Ruínas Submersas | 4 | 1,32 s | 0,00 s | 3 |
| 17 — Ilhas da Maré | 3 | 0,94 s | 0,94 s | 0 |
| 18 — Gruta do Mergulho | 4 | 1,30 s | 0,09 s | 2 |
| 19 — Canais do Relógio | 3 | 1,32 s | 1,32 s | 0 |
| 20 — Santuário da Corrente | 6 | 0,75 s | 0,75 s | 0 |

Zero significa que existe uma posição de coleta aproximada na região respirável; não significa que o caminho completo até o objetivo seja instantâneo. A análise anterior já indicava acesso geométrico ao ar; as novas bolsas reduzem a repetição de subidas e descidas para a coleta, sem mudar o tempo da fase nem o combate.

Mantidos: 12 segundos de oxigênio, consumo de 1/s, recuperação de 9/s na água com ar e 6/s em terra; dano por falta de ar; 45 segundos em Canais do Relógio; inimigos, objetivos, guardião, física de natação e volume da água. As cinco bolsas novas não intersectam terreno ou armadilhas. O jogador não fica imune a inimigos dentro das bolsas. A interface exibe a reserva, alerta aos 6 e 3 segundos e indica recuperação, além de mostrar a chave nas fases aquáticas. Salas secretas mantêm regiões de respiração isoladas. Execute `python tools/audit_oxygen.py` para repetir a estimativa. Testes de partidas completas e avaliação no Android ainda necessários.
