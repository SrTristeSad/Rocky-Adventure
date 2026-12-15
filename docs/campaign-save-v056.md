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
