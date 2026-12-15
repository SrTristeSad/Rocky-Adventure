# Rocky Adventure — Windows de teste

O preset Windows Teste exporta um executável x86_64 do Godot 4.3 com o PCK separado. Extraia o ZIP inteiro e abra Rocky Adventure.exe. Mantenha Rocky Adventure.pck na mesma pasta. Não requer Godot, Python ou SDK no PC do jogador. O pacote é debug, sem Authenticode; não é instalador ou versão final. O modo teste da campanha permanece disponível. Não desative antivírus para executá-lo. O jogo usa OpenGL Compatibility e seus controles de teclado/gamepad já existentes.

A automação exporta no Linux com os templates oficiais Windows x64, roda a validação completa e transfere o candidato para um runner Windows. Verifica SHA-256 dos arquivos, abre o executável em modo headless e exige a criação das 30 fases a partir do PCK e presença de texturas/JSON de cenário, com os dados de usuário isolados e sem ler o save do jogador. Somente após esse teste publica rocky-windows-x64-test, por 14 dias. Esse teste não avalia FPS, desenho na GPU, entrada física ou compatibilidade de cada PC Windows 10. Os assets privados instalados localmente e ignorados pelo Git não entram no pacote.

Em paralelo, o erro Android da execução 49615447148 foi localizado na configuração de exportação após os testes passarem. A importação ETC2/ASTC foi habilitada, exigida pelo exportador Android do Godot 4.3 (platform/android/export/export_plugin.cpp e editor/import/resource_importer_texture_settings.cpp, tag 4.3-stable). Essa é uma correção de configuração a verificar na próxima execução Android, não uma confirmação de que todos os bloqueios foram resolvidos.

A versão de gameplay permanece 0.56.2. O comando especial --rocky-package-smoke somente atua em build debug com feature rocky_test; não lê a campanha normal e termina o processo automaticamente. Na abertura normal, o comportamento do jogo não muda.

## v0.57 — controles de PC

A tela cheia sem exclusividade pode ser alternada com F11 ou pelos botões do menu de campanha e da pausa. Ao retornar, restaura o modo anterior de janela normal/maximizada; a resolução lógica de 480x270 e as proporções permanecem as mesmas. A escolha vale somente para a sessão, sem alteração do save. Os botões de tela são omitidos no Android e em execuções headless.

O analógico esquerdo usa as quatro direções assinadas, com zona morta 0.25, ligado às mesmas ações de movimento e natação já usadas pelo teclado, D-pad e toque. Start pausa/retoma e atua como Voltar nas telas de resultado/oficina; não substitui nenhuma ação de combate. F11 e Start são processados antes do foco dos controles. A instalação do InputMap é idempotente. Nenhuma fase, mapa, colisão, arte, velocidade máxima ou regra de progressão foi modificada.

A regressão automatizada verifica vínculos de direção, sinais opostos, zona morta, teclado, D-pad, instalação repetida e a transição real de pausa/retomada por evento Start. A abertura dos 30 mapas no pacote Windows continua obrigatória. O redimensionamento real em GPU e o funcionamento de um controle físico ainda precisam de teste manual.

A v0.56.2, commit 523f31c3e842ca28aa6411d00dda6a4a361bab4c, foi aprovada nas três execuções: validação 49616785763, Windows 49616785901 (30 fases no executável nativo headless), Android 49616785951 (APK assinado e manifesto verificado). Artefatos privados: Windows 16917475301 (30.450.473 bytes) e Android 16917965208 (48.331.140 bytes). A v0.57 permanece experimental até aprovação dos testes.
