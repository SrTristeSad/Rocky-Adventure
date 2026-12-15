# Rocky Adventure — v0.54 experimental: pacote Android de teste

A v0.53 com o executor local (run 49598072280), a v0.52.1 e a baseline v0.51 ainda retornam falha de CI sem logs acessíveis. Esta atualização permanece em development/android-diagnostics; não foi mesclada à main.

## Exportação

O preset Android Teste usa os templates oficiais do Godot 4.3 (APK debug, sem Gradle personalizado), GL Compatibility e as arquiteturas armeabi-v7a e arm64-v8a. O pacote com.srtristesad.rockyadventure.test é provisório e separado de uma futura publicação. Não é configuração AAB/release da Play Store. A versão de código é 54. O jogo mantém orientação e resolução existentes, tela imersiva, controles móveis automáticos e não solicita permissões de Internet ou armazenamento externo no preset. Nenhuma chave de assinatura foi incluída.

Os mapas e o arquivo de cenários são JSON lidos por FileAccess, portanto o preset os inclui explicitamente. Ferramentas e documentação não devem entrar no APK. As artes licenciadas instaladas localmente continuam sujeitas à licença original; não redistribua o APK sem confirmar os direitos.

## Requisitos no PC

Use Godot 4.3 com templates de exportação correspondentes. Configure no Editor Settings os caminhos do OpenJDK 17 e Android SDK; para esta versão, consulte https://docs.godotengine.org/en/4.3/tutorials/export/exporting_for_android.html (SDK Platform 34, Build-Tools 34.0.0 e Platform-Tools). A versão 4.3 não é a versão atual do motor. O preset serve apenas para teste instalado manualmente, não certifica requisitos atuais da Play Store. O script não instala SDK, não altera chaves, nem envia APK para nenhum serviço.

### Windows

```bat
android-teste.bat build --godot "C:\Godot\Godot_v4.3-stable_win64_console.exe" --sdk "%LOCALAPPDATA%\Android\Sdk"
```

A pasta .export/android/data-hora contém logs de cada etapa, build-summary.json e, em caso de sucesso, rocky-test.apk. O script exige a validação estática, importação, smoke test de 30 fases, exportação, integridade ZIP, os 30 mapas e cenário iguais aos originais, as duas bibliotecas do motor e verificação criptográfica com apksigner. Se falhar, o arquivo parcial, quando existente, recebe extensão .unverified. Não instale o arquivo parcial. Os testes estáticos usam arquivos ZIP fictícios, não APKs executáveis.

### Teste em aparelho

Instale manualmente somente o APK verificado, ou use adb install -r com o caminho do APK, no seu próprio aparelho conectado. Este pacote de teste tem armazenamento de campanha separado. Em caso de assinatura incompatível, não desinstale uma versão que contenha progresso importante sem fazer backup.

Ative o diagnóstico pelo menu de pausa, jogue e escolha Salvar relatório. Conecte o aparelho por USB com depuração autorizada e rode:

```bat
android-teste.bat report --sdk "%LOCALAPPDATA%\Android\Sdk"
```

O script usa adb exec-out run-as para copiar apenas o JSON do próprio pacote debug, sem root e sem permissões extras. Com vários aparelhos, informe --serial. Se a versão não for debuggable ou o relatório não existir, a cópia falha; não cria arquivo falso. O resultado fica em .validation/android/ com timestamp. O usuário deve salvar o relatório antes de trocar de fase.

## Checklist de alfa

- Instalação e início do jogo sem falha.
- Landscape/tela imersiva, escala e toque simultâneo; iniciar, atacar, pular, escudo e pausa.
- Testar pelo menos uma fase de cada região, especialmente a água, vagonetes, vapor e guardiões.
- Salvar e carregar progresso, pausa/retorno de segundo plano, relatório JSON.
- Medir FPS e quadros longos durante combate e movimentação, não somente menus.
- Testar campanha completa e distribuição de licenças antes da publicação.

O pacote real não foi gerado: o ambiente desta sessão não possui Godot nem Android SDK. O preset e os scripts precisam de validação em execução real. Nenhum FPS em telefone foi medido.

## Revisão 0.54.1: verificação do manifesto e abertura em aparelho

A verificação agora usa também aapt dump badging, além de apksigner e inspeção do ZIP. Exige o identificador de teste, a versão do projeto, code 55, aplicativo debuggable, atividade de abertura e ambas as arquiteturas ARM; rejeita permissões de Internet e acesso externo a arquivos/mídia. O formato de recursos assets/ foi conferido no exportador oficial do Godot 4.3-stable. A verificação de um APK existente não demonstra que seu código-fonte passou no smoke test.

Use Python 3.9 ou superior. Os comandos abaixo verificam um APK existente (substitua o caminho pelo arquivo real):

```bat
android-teste.bat verify --apk "C:\Rocky\rocky-test.apk" --sdk "%LOCALAPPDATA%\Android\Sdk"
android-teste.bat device --apk "C:\Rocky\rocky-test.apk" --sdk "%LOCALAPPDATA%\Android\Sdk"
```

O segundo comando instala/atualiza somente o pacote de teste verificado, fecha a instância anterior desse aplicativo e abre a atividade validada. Confere conexão, ABI, retorno da instalação, Status: ok, persistência do PID em dois pontos separados por cinco segundos e acesso run-as. Não desinstala aplicativos, não limpa dados, não permite downgrade, não concede permissões e não altera a campanha. Use --serial com vários dispositivos. Exige um aparelho autorizado por USB; o comando é uma ação explícita do usuário. Os logs ficam em .validation/android/data-hora, com verification-summary.json. Uma aprovação indica apenas que o pacote abriu e que seu processo permaneceu ativo, não que a interface ou a campanha funcionam integralmente.

Cinco novos testes Python do parser e da sequência de ADB foram executados neste ambiente Linux com entradas fictícias e passaram. Cobrem contrato correto, versões/pacotes inválidos, permissões/ABIs, sequência correta e interrupção diante de falhas. Não houve execução real do APK, aapt, apksigner ou ADB; Godot e Android SDK permanecem indisponíveis. O run 49600868057 continua com falha e logs inacessíveis. A main permanece inalterada.

## Atualização v0.55

O preset de teste passou a incluir a feature `rocky_test` (versão de código 56). O modo teste permite selecionar todas as fases sem escrever o progresso da campanha. As verificações da v0.54.1 continuam intactas. Veja `docs/test-sandbox-v055.md`.

## Correção v0.55.1 — exportador Android

A revisão encontrou uma corrupção real em tools/android_test.py, com código duplicado dentro de expressões regulares e uma segunda implementação de build. O arquivo foi reconstruído, preservando os comandos build, verify, device e report, a assinatura e a inspeção do manifesto. A versão do projeto é 0.55.1, code 57. O executor rejeita configurações de versão ausentes ou ambíguas, impede a exportação após falha no smoke test e coloca pacotes com manifesto inválido em quarentena (.unverified). Seis testes novos exercitam a entrada Python, versão, fluxo de build, rejeição, quarentena e verificação sem instalação. A validação local Python dos 19 testes passou; as ferramentas de exportação e os APKs nesses testes são simulados. O Godot e o SDK não estão disponíveis neste ambiente, portanto o motor, APK real e Android físico continuam pendentes. Nenhuma mecânica ou save de campanha foi alterado.

## Validação recuperada e integração da v0.56.2

A execução 49613035008 (segunda tentativa, job 152794163021) passou em 15/12/2026: 19 testes Python, 30 fases instanciadas com zero falhas, recuperação do save e modo de teste, auditoria de 2.401 consultas e captura visual sem falhas. A main foi avançada para o commit validado 51a01d761156d1b02481d4dfa158e6b13a3509af. Isso confirma os testes de execução no Godot 4.3 no Linux, não um playthrough completo ou teste físico Android.

### Primeira exportação automatizada Android

O workflow `Build Rocky Android test APK` usa o SDK 34 e OpenJDK 17, templates oficiais do Godot 4.3-stable e o executor `tools/android_test.py build`. A geração é condicionada aos testes, conferência dos arquivos, assinatura e manifesto do APK. O pacote aprovado será publicado como artefato privado `rocky-android-test` por 14 dias; os logs ficam separados. A assinatura é uma chave de debug descartável por execução, não uma chave de publicação. APKs de execuções diferentes podem não permitir atualização entre si; não desinstale uma versão com progresso importante. Nenhuma chave é publicada nos artefatos. O pacote é apenas para teste, sem upload à Play Store. A validação em aparelho físico continua pendente. O workflow usa apenas os assets presentes no checkout; não inclui os pacotes licenciados instalados localmente e ignorados pelo Git. A versão do jogo permanece 0.56.2 (code 60).
