<p align="center"><img src="Resources/icon-1024.png" width="160" alt="Ícone do TecTec: tecla amarela com Ç"></p>

<h1 align="center">TecTec: som de teclado mecânico no Mac 🇧🇷</h1>

<p align="center">App grátis e open source que toca um switch mecânico de verdade a cada tecla. Feito para o teclado ABNT2, e nada do que você digita é guardado.<br><em>Free, open-source mechanical keyboard sounds for Mac. Nothing you type is stored.</em></p>

<p align="center">
  <a href="https://github.com/rafabittt/tectec/releases/latest"><b>Baixar / Download</b></a> ·
  <a href="https://rafabitt.com.br/tectec/">Site (teste o som no navegador)</a> ·
  <a href="https://rafabitt.com.br/tectec/en/">Website in English</a> ·
  macOS 13+ · Apple Silicon e Intel
</p>


Fica na barra de menus e toca um som de switch mecânico a cada tecla.
É uma alternativa gratuita e open source ao [Klack](https://tryklack.com/), que é um app pago ([Mac App Store](https://apps.apple.com/us/app/klack/id6446206067), conferido em dezembro de 2026). O código é próprio e os sons são **gravações reais de 13 switches** do projeto open source [kbsim](https://github.com/tplai/kbsim) (licença MIT, © Thomas Lai; ver `Resources/Switches/LICENSE-kbsim.txt`). Nenhum som ou arquivo do Klack foi usado, e o TecTec não tem relação com o Klack nem com o desenvolvedor dele.

**In English:** TecTec is a free, open-source alternative to Klack for macOS. It lives in the menu bar and plays real mechanical switch recordings (13 switches) on every key press, with spatial sound mapped to the keyboard. It stores and sends nothing you type, and password fields never reach it. Requires macOS 13 or later. Not affiliated with Klack. [Try the sounds in your browser](https://rafabitt.com.br/tectec/en/).

## Recursos

- **13 switches reais**, agrupados por tipo:
  - *Lineares*: NovelKeys Cream, Gateron Black Ink, Gateron Red Ink, Cherry MX Black, Alpaca, Turquoise Tealios
  - *Táteis*: Holy Panda, Cherry MX Brown
  - *Clicky*: Cherry MX Blue, Kailh Box Navy, SKCM Blue Alps
  - *Clássicos especiais*: Buckling Spring (IBM Model M), Topre
- Som de apertar e de soltar gravados separadamente, um por fileira do teclado; Espaço, Enter e Backspace têm gravação própria (menos no MX Blue, que usa a fileira de baixo).
- **Som vem do lado da tecla** (em inglês, *Sound Comes From the Key’s Side*): áudio espacial pelo layout físico ABNT2: Ç, ~, ´ e a tecla /? ficam no lugar certo. Também tem o modo HRTF para fone de ouvido.
- Variação aleatória de tom, volume, opções **Não repetir com a tecla segurada** (*Don’t Repeat While a Key Is Held*) e abrir ao iniciar o Mac.
- **Pacotes personalizados** em `~/Library/Application Support/TecTec/Pacotes/<Nome>/`:
  - arquivos `<código>-down.wav` e `<código>-up.wav` (códigos uiohook: 30 = A, 57 = espaço, 28 = Enter, 39 = Ç…) com `default-down.wav` opcional; ou
  - pacotes do **Mechvibes** (`config.json`, tipos single e multi). Formatos: wav, mp3, m4a, aiff e caf. O macOS não lê `.ogg`.

## O TecTec grava o que eu digito?

Não. Ele só percebe qual tecla foi apertada para tocar o som dela, e não guarda nem envia nada.
Campos de senha não disparam som, porque o macOS esconde esses eventos (Secure Input).
A escuta fica em [`KeyMonitor.swift`](Sources/TecTec/KeyMonitor.swift), para quem quiser conferir.

## Como colocar som de teclado mecânico no Mac

1. Baixe o **TecTec-x.y.z.dmg** em [Releases](https://github.com/rafabittt/tectec/releases/latest) e arraste o TecTec para Aplicativos.
2. Abra o app. Um ícone com Ç aparece na barra de menus.
3. O macOS pede a permissão **Monitoramento de Entrada**: ative o TecTec em
   *Ajustes do Sistema → Privacidade e Segurança → Monitoramento de Entrada*.
   Se o ícone continuar com ⚠️, use **Já permiti, reiniciar o TecTec** (*I Allowed It, Restart TecTec*) no menu.

O app é assinado com Developer ID e notarizado, então abre sem aviso de segurança.
Requer macOS 13 ou mais recente; o binário é universal (Apple Silicon e Intel).

### Atualizações

O TecTec usa o [Sparkle](https://sparkle-project.org): verifica uma vez por dia se há versão nova
(lendo o [`appcast.xml`](appcast.xml) deste repositório) e mostra a janela de atualização com as novidades.
Também dá para verificar na hora em **Procurar atualizações…** no menu.

## Compilar a partir do código

Precisa do Xcode (ou das Command Line Tools).

```bash
git clone https://github.com/rafabittt/tectec.git
cd tectec
./build.sh && open TecTec.app
```

O build local é assinado ad-hoc com um requisito fixo pelo identificador `br.tectec.app`, então recompilar
não derruba a permissão. Se ela sumir mesmo assim, rode `tccutil reset ListenEvent br.tectec.app` e abra o app de novo.

### Lançar uma versão (mantenedor)

1. Suba `VERSION` e `BUILD` em [`version.env`](version.env). O `BUILD` precisa sempre aumentar: é o que o Sparkle compara.
2. Opcional: escreva as novidades em `dist/notes-<versão>.html`.
3. Rode `tools/release.sh --publish`. Ele assina com Developer ID, notariza, gera o DMG, assina a atualização
   (chave EdDSA no Keychain, conta `tectec`), cria o GitHub Release e faz push do `appcast.xml`.

### Site (GitHub Pages)

O site fica em `docs/` e é gerado por `python3 tools/site/build.py` (português na raiz, inglês em `/en/`).
O teste interativo usa os mesmos sons do app, em `docs/sounds/`.

As imagens foram geradas com o Higgsfield (`tools/hf.mjs`, com limite de gasto). Para gerar novas:
copie `.env.example` para `.env`, cole sua chave da API e rode, por exemplo,
`node tools/hf.mjs run higgsfield-ai/soul/v2/standard site-src/prompts/hero2.json site-src/generated/hero --ledger site-src/ledger.json --cap 1`.
O `.env` nunca vai para o Git.

## Estrutura

```
Sources/TecTec/
  main.swift          menu, preferências, permissão
  KeyMonitor.swift    CGEventTap listen-only (teclas e modificadores)
  SoundEngine.swift   AVAudioEngine, vozes, espacialização, baixa latência
  Switches.swift      catálogo dos switches e montagem do banco de sons
  Layout.swift        layout físico ABNT2 e mapa kVK → uiohook
  CustomPacks.swift   pacotes do usuário / Mechvibes
tools/release.sh      release assinado + notarizado + appcast
tools/appcast.py      adiciona a versão ao feed do Sparkle
Resources/Switches/   gravações (kbsim, MIT)
Resources/AppIcon.icns  ícone (gerado por scripts/make-icon.swift)
```

## Mais apps grátis · More free apps

Outros apps de Mac grátis e open source do mesmo autor / Other free, open-source Mac apps by the same author: [rafabitt.com.br](https://rafabitt.com.br/).

## Licença e créditos

- Código: [MIT](LICENSE).
- Atualizações: [Sparkle](https://github.com/sparkle-project/Sparkle) (MIT).
- Sons dos switches: [kbsim](https://github.com/tplai/kbsim), © Thomas Lai, MIT ([cópia da licença](Resources/Switches/LICENSE-kbsim.txt)).
- Nomes de switches (Cherry MX, Gateron, Kailh, NovelKeys, Topre etc.) são marcas dos seus donos e aparecem só para descrever o som. O TecTec não tem relação com o Klack nem com esses fabricantes.

Contribuições são bem-vindas: novos switches, melhorias no layout ABNT2 e traduções.
