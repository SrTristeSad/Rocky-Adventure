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
