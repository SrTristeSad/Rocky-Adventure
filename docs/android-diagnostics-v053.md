# Diagnóstico de desempenho — v0.53 (branch experimental)

A v0.52.1 não foi aprovada na validação; tanto a execução original 49593875503 quanto sua repetição terminaram com falha, sem etapas, logs ou artefatos acessíveis. O endpoint de logs retornou BlobNotFound. Não é possível determinar se houve falha de infraestrutura ou de código. Por isso esta atualização fica isolada em `development/android-diagnostics` até a validação da base. A main não é alterada.

## Uso
1. Inicie uma fase e abra o menu de pausa.
2. Ative **Diag.: ligado** e continue jogando.
3. O painel compacto aparece depois do título inicial, mostrando FPS médio da última janela, maior intervalo entre quadros, tempos do motor de processamento/física, memória estática do Godot e chamadas de desenho, quando disponíveis.
4. Pause ou conclua a fase e pressione **Salvar relatório**. O arquivo local é `user://rocky-performance.json`; cada exportação substitui o relatório anterior. O caminho absoluto aparece no log do jogo. No Android, user:// pertence ao armazenamento privado do aplicativo; a extração dependerá da configuração do APK e do dispositivo.
5. Desligue o diagnóstico para interromper a coleta. A opção não modifica o save da campanha, não envia dados à internet e começa desligada em cada abertura do jogo.

## Métricas
Os intervalos usam relógio monotônico (microssegundos) durante a partida ativa. A pausa, perda de foco, segundo plano e transição de fase reiniciam a referência temporal. Não descartamos quadros longos durante a partida. O resumo abrange todos os intervalos registrados na fase, inclusive janelas incompletas. As últimas 600 janelas de aproximadamente um segundo ficam em memória, com contador de amostras antigas descartadas; o agregado não é perdido. Alternar o diagnóstico preserva as amostras anteriores da mesma fase; começar outra fase ou reiniciar limpa os dados.

FPS e intervalo não são a frequência física configurada. Tempos de processamento e física são valores do monitor do Godot; memória estática não é RAM total/RSS, e chamadas de desenho não medem carga da GPU. Alguns contadores podem estar indisponíveis em exportações. Não há estimativa de temperatura ou bateria, nem coleta de identificadores pessoais.

## Verificação
Testes determinísticos de intervalos, pausa, quadro longo, desligamento, exportação JSON, capacidade máxima e troca de fase foram adicionados ao smoke test. A branch tem gatilho de validação separado. Não existe ainda medição feita em aparelho Android real nem APK novo validado.

## Validação alternativa

A execução da v0.53 experimental (49596074635) e o controle isolado da v0.51 (49597596320) falharam sem logs acessíveis. A investigação prossegue sem alterar a main. O runner local e o BAT foram adicionados para executar os mesmos testes no PC e guardar a primeira falha. Veja `docs/local-validation.md`.
