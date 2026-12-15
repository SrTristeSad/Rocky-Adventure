# Validação local independente do GitHub

Em 15/12/2026, a v0.52.1, a v0.53 experimental e uma nova execução isolada da v0.51 (última versão aprovada) falharam sem logs, etapas detalhadas ou artefatos. A branch validation/baseline-v051 contém a v0.51 com apenas o gatilho de CI alterado. Execuções: 49593875503, 49596074635 e 49597596320. A indisponibilidade do ambiente é uma hipótese forte, mas não exclui regressões nas versões mais recentes. Nenhuma alteração de gameplay ou integração na main foi feita.

## Windows

Requisitos: Python 3 e Godot 4.3 (preferencialmente o executável _console.exe). Não instala programas, não baixa dependências e não exige Docker. Abra o terminal na pasta do projeto.

```bat
validar-local.bat --static-only
validar-local.bat --godot "C:\Godot\Godot_v4.3-stable_win64_console.exe"
validar-local.bat --godot "C:\Godot\Godot_v4.3-stable_win64_console.exe" --visual
```

Substitua o caminho pelo executável real. Se o Godot 4.3 estiver no PATH, na raiz do projeto ou na pasta bin com o nome oficial do console, basta executar validar-local.bat. Também é possível definir GODOT_BIN. Em Linux, execute python3 tools/validate_local.py com os mesmos argumentos.

A opção --static-only executa apenas o validador de dados e código Python. A execução padrão também importa o projeto e exige que as 30 fases sejam instanciadas, em ordem, sem erros de script ou falhas no smoke test. --visual acrescenta a captura real de 90 imagens e a galeria; precisa de uma sessão gráfica. Não confunda sucesso estático com sucesso no motor nem com aprovação em Android.

## Relatórios

Cada execução cria uma pasta .validation/data-hora, ignorada pelo Git, com logs separados e summary.json. O runner interrompe no primeiro erro, registra o código de saída ou timeout e informa o caminho dos arquivos. Não reaproveita logs anteriores. A opção --output permite selecionar outra pasta de resultados. Os testes do jogo usam saves temporários, conforme o smoke test e o capturador existentes. O runner não modifica o progresso real.

## Autotestes do runner

```bat
python -m unittest discover -s tools -p test_validate_local.py
```

Foram executados quatro testes unitários do runner em Linux, com processos de teste e projeto temporário: aprovação/rejeição dos marcadores, códigos de saída e logs, timeout, caminho do executável e resumo estático em sucesso/falha. Todos passaram. Isso não é uma execução do projeto no Godot; a execução do arquivo BAT em Windows e os testes completos do jogo ainda precisam ser confirmados.
