# Rocky Adventure — reconstrução medieval 0.58.0

A branch development/medieval-rebuild usa Adventure.tscn como entrada.
A campanha de 30 fases foi preservada no código, mas não está acessível
pelo menu novo e não usa o mesmo arquivo de progresso.

Primeiro recorte: trilha -> povoado -> bosque profundo -> entrada de masmorra.
Há retorno à área anterior pela extremidade esquerda, descanso no abrigo,
combate de espada e criaturas identificadas como boar, snail e bee.
Não há cristais, plataformas soltas, caixas, torres, moedas ou módulos.
Os inimigos não são exigidos para abrir as passagens. O povoado é seguro.
Vida acompanha o jogador nas transições. A morte restaura o ponto de entrada
ou descanso, sem contador finito de tentativas. O progresso é salvo por área,
não por posição exata; os inimigos reaparecem ao revisitar uma área.

A arte vem dos atlas Hero Knight e High Forest já existentes e do novo
atlas de abrigo/colmeia composto a partir de recortes do High Forest.
Os quatro ZIPs adicionais foram examinados, mas Dungeon tileset e
Enemy Animations Set ainda não são integrados neste recorte.
O interior da masmorra, NPCs, inventário, missões, escalada e chefes são
etapas posteriores. Não substituir arte por inimigos da campanha antiga.

Controles: A/D ou setas, espaço/Z, X/J ataque, K/Ctrl defesa, L/Shift esquiva,
V interação, Esc pausa, F11 tela cheia, ou controle/touch existentes.
O teste de desktop e Android não foi executado nesta etapa.

## 0.58.1 — Antigas celas

A quarta área tem piso e teto de pedra, colunas, celas, tochas e dois esqueletos do primeiro conjunto original de animações. O baú na sala de guarda contém a chave que abre o portão por interação. A chave descoberta e a passagem aberta são persistidas no save de jornada; não há moedas ou obrigação de derrotar inimigos. O segundo esqueleto e o vampiro continuam reservados para outros encontros. A passagem final ainda termina em uma tela provisória; o castelo e o restante da masmorra não estão implementados.

## 0.58.2 — Galeria subterrânea

A quinta área conecta as celas ao fundo da masmorra. Corredor inferior contínuo com dois guardas; galeria elevada opcional, acessível por degraus de 32 px, apoiada visualmente em colunas de pedra. Ambas as rotas chegam à mesma saída; não há chaves nem contagem de mortes adicionais. Um nicho iluminado na galeria funciona como descanso e checkpoint local. O segundo esqueleto original usa 51 quadros (6+10+15+5+15) e quatro pontos de vida; os dois golpes ativos ocorrem nos quadros 5 e 10 da tira de ataque, respeitando a invulnerabilidade e a defesa do cavaleiro. O vampiro e a continuação depois da galeria ainda não foram integrados. As escolhas de layout e balanceamento são provisórias até teste jogável.
