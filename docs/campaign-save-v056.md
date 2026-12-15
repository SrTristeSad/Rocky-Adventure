# Rocky Adventure — v0.56 experimental: proteção do save

O formato ConfigFile e o nome rocky_campaign.cfg permanecem os mesmos. Os saves antigos com registros de fase, incluindo os anteriores às configurações de oficina, som e toque, são aceitos. Não há alteração das moedas, recompensas, preços, dificuldade ou requisitos de desbloqueio.

## Protocolo

1. Valida a estrutura dos registros, tipos e tempos finitos. Campos opcionais antigos mantêm os padrões.
2. Grava a nova configuração em rocky_campaign.cfg.pending, descarrega o buffer e relê o conteúdo para confirmar igualdade dos dados.
3. Se o save principal anterior for válido, move-o para rocky_campaign.cfg.bak. Se for inválido, preserva-o em rocky_campaign.cfg.corrupt, sem substituir o backup.
4. Renomeia o temporário para o save principal. Se houver erro, não confirma a gravação. A transação da oficina continua dependendo do retorno de sucesso antes de aplicar a compra.

Na inicialização, o arquivo principal válido tem prioridade; caso contrário, é usada a última cópia válida. O arquivo pending nunca é promovido automaticamente, porque pode conter uma compra que retornou falha. O menu informa recuperação de backup ou problema de leitura/gravação. O arquivo .corrupt conserva a última versão inválida movida; o backup conserva a geração válida anterior. Se não houver nenhum save válido, o jogo inicia com os padrões, informando quando encontrou um arquivo ilegível. O próximo salvamento preserva o principal inválido em .corrupt, se existir.

Não é um sistema de backups ilimitados nem garantia contra falha física, limpeza de dados, desinstalação ou interrupções do armazenamento; o protocolo reduz o risco de perda durante o salvamento e pressupõe um único processo gravando o save. O diagnóstico e o sandbox permanecem independentes: a sessão de teste não grava nem o principal nem o backup. Nenhuma sincronização ou coleta externa foi adicionada.

## Verificação

A regressão no Godot exercita save antigo, gravação confirmada, igualdade após leitura, corrupção da estrutura do principal, recuperação do backup, preservação de bytes válidos, arquivo pendente não confirmado, interrupção simulada entre renomes, bloqueio de escrita por diretório e dados inválidos. Também verifica que o sandbox não modifica os arquivos de campanha e limpa somente saves temporários dos próprios testes. A validação estática verifica a ligação do protocolo com o jogo.

O run 49608717382 da v0.55.1 continua sem logs acessíveis. Os testes do motor desta atualização ainda não foram executados com sucesso; não existe validação em Android real. A main permanece intacta.

## Revisão v0.56.1 — nova tentativa de salvamento

A gravação com falha mantém os resultados ou alterações de configuração em memória e marca o save como pendente. O botão Tentar salvar aparece no resultado, no menu da campanha e na pausa quando necessário. A nova tentativa usa o mesmo protocolo temporário/backup. O jogador não precisa refazer a fase para repetir a gravação. O menu indica o progresso pendente; uma gravação bem-sucedida remove o aviso e atualiza a interface. Enquanto pendente, os resultados continuam disponíveis nesta sessão, mas não há garantia de preservação se o aplicativo fechar antes de salvar.

Uma compra ou seleção de módulo que falha continua sendo revertida: não se cria uma cobrança pendente. Se já existia progresso/configuração não salvo, a reversão preserva esse estado anterior. O sandbox não pode gravar nem tentar salvar o progresso normal pendente.

A regressão nova simula falha real de escrita por um diretório bloqueando o temporário, resultado de fase mantido em memória, tentativa ainda bloqueada, saída ao menu, sessão de teste, recuperação após liberar o caminho, transação revertida e ajuste de som pendente. Os casos são executados com save isolado no smoke test. O run 49609932783 da v0.56 falhou sem logs acessíveis; os testes do motor desta revisão ainda precisam ser confirmados. Nenhum APK real foi gerado e nenhuma alteração de mapas ou dificuldade foi feita. Versão de código Android 59.

## Revisão v0.56.2 — tempos fracionários

O Godot 4.3-stable serializa floats em VariantWriter por rtos_fix -> rtoss -> String::num_scientific, que usa o formato C %lg nas builds GCC/MSVC. Portanto a comparação exata entre valores em memória e valores relidos do ConfigFile podia rejeitar tempos legítimos de conclusão. Referências: core/variant/variant_parser.cpp e core/string/ustring.cpp na tag oficial 4.3-stable.

Uma reprodução local em Linux acumulou 1/60 s por quadro durante 600 s e amostrou a cada 37 quadros; o snprintf da biblioteca C com %lg produziu 972 diferenças de igualdade exata em 972 amostras (diferença máxima aproximada de 0,000333334 s). É uma demonstração da formatação, não uma execução do Godot ou uma medida de falhas reais dos jogadores.

A gravação agora serializa uma vez em UTF-8, escreve os bytes, descarrega o buffer, compara byte a byte o temporário e valida a estrutura após leitura. Não exige igualdade binária do float antes e depois da conversão textual. A precisão textual original do Godot continua a mesma; não há mudança de formato, tempo de gameplay ou regras de recompensa. O protocolo de rotação, backup, recuperação e repetição de saves continua intacto.

O smoke test recebeu valores fracionários acumulados a partir de quadros, comparação de um payload diferente ainda válido, bytes iguais com schema inválido e expectativa vazia. O run 49610935535 da v0.56.1 falhou sem logs acessíveis. Godot não está instalado no ambiente e não foi possível baixar o executável (DNS indisponível). A regressão do motor permanece pendente; a main não foi alterada. Versão Android code 60.

## Validação recuperada e integração da v0.56.2

A execução 49613035008 (segunda tentativa, job 152794163021) passou em 15/12/2026: 19 testes Python, 30 fases instanciadas com zero falhas, recuperação do save e modo de teste, auditoria de 2.401 consultas e captura visual sem falhas. A main foi avançada para o commit validado 51a01d761156d1b02481d4dfa158e6b13a3509af. Isso confirma os testes de execução no Godot 4.3 no Linux, não um playthrough completo ou teste físico Android.
