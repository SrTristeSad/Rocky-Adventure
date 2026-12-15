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
