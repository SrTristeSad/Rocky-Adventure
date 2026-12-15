# Auditoria dos guardiões — v0.50

Os confrontos continuam exigindo desviar do ataque e acertar a abertura: o primeiro golpe válido fecha a vulnerabilidade. Não foram alterados HP, padrões, quantidade de projéteis, velocidade de ataque, alcance do protagonista, arenas, dano, condições de vitória ou checkpoints.

| Guardião | HP | Aviso normal | Aviso com metade da vida ou menos | Janela vulnerável |
|---|---:|---:|---:|---:|
| Guardião do Bosque | 4 | 1,10 s | 0,90 s | 2,80 s |
| Sentinela da Pirâmide | 4 | 1,05 s | 0,85 s | 2,60 s |
| Guardião da Geada | 5 | 1,00 s | 0,80 s | 2,45 s |
| Predador da Maré | 5 | 1,10 s | 0,90 s | 2,55 s |
| Sentinela de Aço | 5 | 0,95 s | 0,76 s | 2,35 s |
| Guardião do Núcleo | 6 | 0,88 s | 0,70 s | 2,10 s |

Antes, o aviso era de 0,88/0,70 s para todos e a abertura de 2,25 s, exceto o guardião final (2,10 s). O primeiro chefe é mais tolerante; a exceção aquática compensa deslocamento submerso. O guardião final mantém os prazos originais. Os valores são uma primeira calibração de projeto, não resultados de partidas humanas.

Corrigido o dano por simples contato durante a abertura vulnerável. O corpo continua perigoso durante aproximação, preparação e ataque; projéteis disparados antes da abertura permanecem perigosos. Avisos de rajadas mostram as duas alturas reais de lançamento; disparos em leque e ondas de fogo exibem direções. A barra do guardião mostra o nome do ataque, tempo restante e progresso da fase, sem cobrir o aviso de oxigênio na interface desktop.

A nova regressão exercita aviso normal e enfurecido, direção bloqueada, ambos os ataques do guardião final, contagem exata de projéteis, dano por contato, golpe válido, bloqueio durante preparação, limite de uma abertura por golpe, restauração e proporção do contador. A validação completa no motor e partidas reais usando os dois conjuntos de arte/controles continuam necessárias; não há uma taxa de vitória medida.
