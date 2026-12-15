# Rocky Adventure — v0.55 experimental: sandbox de testes

O APK de teste recebe a feature `rocky_test`. Somente uma execução debug com essa feature (ou a opção local explícita `--rocky-test`) oferece **Modo teste** no menu das fases. A versão normal/release continua com as regras de desbloqueio atuais. Não há alteração dos 30 mapas, inimigos, colisões, física, dificuldade, objetivos ou progressão da campanha.

## Como usar

1. No APK debug exportado pelo preset Android Teste, selecione Modo teste no menu das fases.
2. Escolha qualquer região e qualquer uma das 30 fases, inclusive os seis guardiões. A tela identifica o progresso temporário.
3. O diagnóstico é ligado automaticamente na sessão; pode ser desligado no menu de pausa. Salve o relatório antes de sair ou trocar de fase.
4. Volte às fases e escolha Sair do teste. O progresso normal e as configurações anteriores são restaurados.

O mesmo modo pode ser aberto localmente com Godot 4.3 em execução debug:
```bat
Godot_v4.3-stable_win64_console.exe --path . -- --rocky-test
```

## Isolamento

A sessão guarda uma cópia profunda dos registros, moedas gastas, módulo equipado, seleção e configurações de entrada, áudio, tremor e diagnóstico. O teste inicia com registros e oficina vazios, sem concessão de moedas; todos os mapas válidos ficam acessíveis. Resultados, compras e ajustes da sessão não escrevem o arquivo da campanha. Encerrar o jogo descarta a sessão; sair pelo menu restaura os valores anteriores em memória. O arquivo de diagnóstico é separado e só é salvo sob ação explícita.

O smoke test verifica acesso aos 30 índices válidos, rejeição de índices inválidos, entrada duplicada, abertura direta da fase 30, bloqueio de saída durante uma partida, recuperação do estado normal e igualdade byte a byte do save temporário antes/depois. O teste ainda precisa ser executado pelo motor. Não há APK real disponível: a CI permanece sem logs e a main não foi modificada.
