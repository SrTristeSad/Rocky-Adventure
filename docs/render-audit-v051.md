# Renderização — auditoria v0.51

O viewport lógico continua 480×270 e usa GL Compatibility. A janela de desenho tem margem de 32 px em cada lado. Os índices originais de textura, a posição das células e a animação continuam iguais. O terreno fora da janela não é percorrido por colunas; nas regiões visíveis, apenas as linhas e colunas necessárias são iteradas. A cor do fundo do terreno e a seleção de alvenaria são calculadas uma vez por desenho. Água, espuma e bolhas mantêm o alinhamento original, mas as iterações ficam limitadas à janela. Espinhos, efeitos, projéteis, serras, molas, bandeiras, interruptores e caixas fora da área deixam de emitir comandos gráficos. A corda do gancho conectado é exceção, para não desaparecer ao alcançar uma âncora fora da janela.

Nenhuma rotina de movimento, colisão, IA, temporização ou dano foi alterada. O cenário permanece inteiro no estado da simulação; somente a apresentação é selecionada. As margens também preservam a transição da câmera, tremor e bordas de sprites.

## Verificação

- `tools/smoke.gd`: compara as janelas de células com a seleção exaustiva em quatro posições de câmera de cada fase, incluindo as coordenadas de salas secretas. Exercita limites inteiros, origem fracionária e regiões vazias.
- `tools/capture_stages.gd`: grava 90 amostras com as posições reais de câmera, reconstruindo as iterações da v0.50 e contando os novos intervalos na mesma cena. Registra também o contador de chamadas de desenho do canvas do motor.
- O gerador da galeria valida as 90 amostras e inclui `render-work.json` e `render-summary.json` no artefato de revisão visual. As contagens de colunas/células/bolhas são trabalho de laços de desenho, não chamadas de GPU nem tempo medido; o contador do canvas é uma medição apenas da versão nova.
- Os resultados no GitHub usam Linux e renderizador de software. Ainda não existem medidas de FPS, memória, bateria ou temperatura em um telefone Android real, nem comparação de capturas pixel a pixel.

Próximo passo: medir o jogo durante movimentação real da câmera, com controle por toque, em um aparelho representativo; usar os contadores para decidir as próximas otimizações sem reduzir a qualidade desnecessariamente.
