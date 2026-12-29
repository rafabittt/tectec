#!/usr/bin/env python3
"""Gera o site do TecTec em docs/ (servido pelo GitHub Pages).

    python3 tools/site/build.py

Escreve docs/index.html (português, a principal) e docs/en/index.html (inglês),
além de sitemap.xml e robots.txt. Estilos e efeitos ficam em docs/assets/site.css
e docs/assets/site.js; os sons do teste ficam em docs/sounds/. Sem dependências.
"""
import html
import json
import os
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "docs")
SITE = "https://rafabitt.com.br/tectec/"
REPO_SLUG = "rafabittt/tectec"
REPO = "https://github.com/" + REPO_SLUG
ALL_APPS = "https://rafabitt.com.br/"
LATEST = REPO + "/releases/latest"
VERSION = open(os.path.join(ROOT, "version.env")).read().split("VERSION=")[1].split()[0]
# Mesmo DMG publicado que o atualizador oferece, mesmo se a API estiver fora.
DMG = ET.parse(os.path.join(ROOT, "appcast.xml")).find("channel/item/enclosure")
SIZE = f'{int(DMG.attrib["length"]) / 1_000_000:.1f} MB'.replace(".", ",")
LASTMOD = "2026-12-29"  # atualizar quando mudar o conteúdo das páginas

APPLE = '<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M16.37 12.8c-.02-2.2 1.8-3.26 1.88-3.31-1.03-1.5-2.62-1.7-3.18-1.73-1.35-.14-2.64.8-3.33.8-.69 0-1.74-.78-2.87-.76-1.47.02-2.83.86-3.59 2.18-1.53 2.66-.39 6.6 1.1 8.76.73 1.06 1.6 2.24 2.73 2.2 1.1-.04 1.51-.71 2.84-.71 1.32 0 1.7.71 2.86.69 1.18-.02 1.93-1.07 2.65-2.14.84-1.23 1.18-2.42 1.2-2.48-.03-.01-2.3-.88-2.32-3.5zM14.2 6.33c.6-.73 1.01-1.75.9-2.76-.87.04-1.92.58-2.54 1.31-.56.64-1.05 1.67-.92 2.66.97.08 1.96-.49 2.56-1.21z"/></svg>'
GITHUB = '<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M12 .5a11.5 11.5 0 0 0-3.64 22.41c.58.1.79-.25.79-.56v-2c-3.2.7-3.88-1.37-3.88-1.37-.52-1.33-1.28-1.69-1.28-1.69-1.05-.72.08-.7.08-.7 1.16.08 1.77 1.19 1.77 1.19 1.03 1.77 2.7 1.26 3.36.96.1-.75.4-1.26.73-1.55-2.55-.29-5.24-1.28-5.24-5.69 0-1.26.45-2.29 1.19-3.09-.12-.29-.52-1.46.11-3.05 0 0 .97-.31 3.17 1.18a11 11 0 0 1 5.77 0c2.2-1.49 3.17-1.18 3.17-1.18.63 1.59.23 2.76.11 3.05.74.8 1.19 1.83 1.19 3.09 0 4.42-2.69 5.39-5.26 5.68.41.36.78 1.06.78 2.14v3.17c0 .31.21.67.8.56A11.5 11.5 0 0 0 12 .5z"/></svg>'
STAR = '<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true" style="width:14px;height:14px"><path d="M12 2.5l2.9 6.1 6.6.8-4.9 4.5 1.3 6.6L12 17.3 6.1 20.5l1.3-6.6L2.5 9.4l6.6-.8z"/></svg>'
PLAY = '<svg viewBox="0 0 24 24" fill="currentColor" aria-hidden="true" style="width:12px;height:12px"><path d="M7 4.5v15l13-7.5z"/></svg>'

def ico(path):
    return f'<span class="ico"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">{path}</svg></span>'

I_MAP = ico('<rect x="2.5" y="6" width="19" height="12" rx="2.5"/><path d="M6 10h.01M9 10h.01M12 10h.01M15 10h.01M18 10h.01M8 14h8"/>')
I_BAR = ico('<rect x="3" y="4" width="18" height="16" rx="3"/><path d="M3 8.5h18M15 6.2h3"/>')
I_LOCK = ico('<rect x="5" y="10.5" width="14" height="10" rx="2.5"/><path d="M8 10.5V8a4 4 0 0 1 8 0v2.5"/>')
I_UP = ico('<path d="M12 16V4M7 9l5-5 5 5"/><path d="M4 15v3a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-3"/>')
I_WAVE = ico('<path d="M3 12h2l2-6 3 12 3-9 2 5 2-2h4"/>')
I_CODE = ico('<path d="m8 7-5 5 5 5M16 7l5 5-5 5"/>')
I_PACK = ico('<path d="M3 7.5 12 3l9 4.5-9 4.5z"/><path d="M3 7.5v9L12 21l9-4.5v-9M12 12v9"/>')

# Os mesmos 13 switches do app (Sources/TecTec/Switches.swift)
SWITCHES = [
    ("cream", "NovelKeys Cream", "linear", "POM autolubrificante, grave e levemente arranhado", "self-lubricating POM, deep and slightly scratchy"),
    ("blackink", "Gateron Black Ink", "linear", "pesado, carcaça fumê, thock profundo", "heavy, smoky housing, deep thock"),
    ("redink", "Gateron Red Ink", "linear", "leve, mais agudo e clacky", "light, brighter and clacky"),
    ("mxblack", "Cherry MX Black", "linear", "o linear clássico pesado, seco", "the classic heavy linear, dry"),
    ("alpaca", "Alpaca", "linear", "suave e cremoso, molas leves", "smooth and creamy, light springs"),
    ("turquoise", "Turquoise Tealios", "linear", "lubrificado de fábrica, limpo e poppy", "factory-lubed, clean and poppy"),
    ("holypanda", "Holy Panda", "tactile", "bump forte e arredondado, marcante", "strong rounded bump, punchy"),
    ("mxbrown", "Cherry MX Brown", "tactile", "bump suave, o tátil de escritório", "gentle bump, the office tactile"),
    ("mxblue", "Cherry MX Blue", "clicky", "clique agudo da jaqueta, o barulhento clássico", "sharp jacket click, the loud classic"),
    ("boxnavy", "Kailh Box Navy", "clicky", "clique de barra de mola, alto e pesado", "click-bar switch, loud and heavy"),
    ("bluealps", "SKCM Blue Alps", "clicky", "Alps vintage dos anos 80, clique cristalino", "vintage 1980s Alps, crystal-clear click"),
    ("buckling", "Buckling Spring", "special", "mola que flamba, o som do IBM Model M", "a buckling spring, the IBM Model M sound"),
    ("topre", "Topre", "special", "eletrocapacitivo de borracha, thock abafado", "electrocapacitive rubber dome, muted thock"),
]
DEFAULT = "holypanda"


def sounds_answer(intro, labels, outro):
    """Lista os switches por tipo, a partir de SWITCHES, para a resposta das perguntas frequentes."""
    groups = [f"{label}: " + ", ".join(n for _, n, t, *_ in SWITCHES if t == kind) for kind, label in labels]
    return f"{intro} {'; '.join(groups)}. {outro}"


SOUNDS_PT = sounds_answer(
    f"São {len(SWITCHES)} switches gravados de verdade.",
    [("linear", "Lineares"), ("tactile", "táteis"), ("clicky", "clicky"), ("special", "clássicos")],
    "Dá para ouvir todos nesta página antes de baixar.")
SOUNDS_EN = sounds_answer(
    f"{len(SWITCHES)} recorded switches.",
    [("linear", "Linear"), ("tactile", "tactile"), ("clicky", "clicky"), ("special", "classics")],
    "You can hear all of them on this page before downloading.")

PT = dict(
    lang="pt-BR", path="", base="", dev="Desenvolvido por", other="en/", other_label="English", other_hreflang="en",
    title="App grátis de som de teclado mecânico para Mac | TecTec",
    og_locale="pt_BR", og_locale_alt="en_US", og_img="og.jpg", og_alt="TecTec: Cada tecla, um tec. Teclado mecânico escuro com uma tecla amarela em destaque",
    desc="Seu Mac com som de teclado mecânico a cada tecla. 13 switches reais, feito para o ABNT2, grátis e sem guardar o que você digita. Teste no navegador.",
    faq_k="Perguntas", faq_h="Perguntas frequentes",
    faq=[("O TecTec é uma alternativa gratuita ao Klack?", "Sim. O TecTec também toca som de teclado mecânico no Mac, mas é grátis e open source (MIT), com sons próprios do projeto kbsim e o layout ABNT2. O Klack é um app pago, vendido na Mac App Store (conferido em dezembro de 2026). O TecTec não tem relação com o Klack nem com o desenvolvedor dele.", ("Klack na Mac App Store", "https://apps.apple.com/us/app/klack/id6446206067")),
         ("É grátis mesmo?", "Sim. Sem teste, sem assinatura, sem anúncio e sem compra dentro do app. O código está no GitHub com licença MIT.", None),
         ("O TecTec grava o que eu digito?", "Não. Ele só percebe qual tecla foi apertada para tocar o som dela, e não guarda nem envia nada. É para isso que o macOS pede a permissão Monitoramento de Entrada. Campos de senha nem chegam até o app (Secure Input do macOS), e o código é aberto para quem quiser conferir.", None),
         ("Quais sons de teclado mecânico vêm no app?", SOUNDS_PT, None),
         ("Funciona no teclado do MacBook e em outros layouts?", "Sim, em qualquer teclado, do próprio MacBook ou externo. No ABNT2, teclas como Ç, ~ e ´ soam no lugar certo; nos outros layouts, o som espacial usa a posição física de cada tecla no mapa ABNT2, que é quase igual.", None),
         ("Quais Macs são compatíveis?", "macOS 13 ou mais recente, em Macs com Apple Silicon ou Intel.", None)],
    skip="Pular para o conteúdo",
    nav=[("#testar", "Testar"), ("#recursos", "Recursos"), ("#instalar", "Instalar"), ("#faq", "Perguntas")],
    download="Baixar",
    eyebrow="Grátis e open source · macOS 13 ou mais recente",
    h1="Cada tecla, um <em>tec</em>.", h1_sub="Som de teclado mecânico no Mac, grátis.",
    lead="O TecTec é um app de barra de menus que toca um switch mecânico de verdade a cada tecla que você aperta. São 13 gravações reais, com som espacial pelo layout ABNT2, e nada do que você digita é guardado.",
    cta="Baixar para Mac", cta2="Ver no GitHub",
    meta='Versão <span data-version>{v}</span> · <span data-size>{s}</span> · Apple Silicon e Intel · Assinado e notarizado · by <a href="https://github.com/rafabittt">rafabittt</a>',
    hint='Psiu: aperta qualquer tecla. Até o <kbd>Ç</kbd>.',
    types={"linear": "Lineares", "tactile": "Táteis", "clicky": "Clicky", "special": "Clássicos"},
    menu_on="Sons ativados", menu_upd="Procurar atualizações…", menu_quit="Sair",
    menu_alt="Menu do TecTec na barra de menus. Clique num switch para ouvir.",
    p_kicker="Testa aí", p_h="Digita. Ouve. Escolhe o seu.",
    p_p="São 13 switches gravados de verdade, apertando e soltando. Aperta qualquer tecla, ou toca no teclado aqui embaixo, e troca de switch para comparar. Com fone, repara: o Q soa na esquerda, o Ç na direita.",
    board_label="Teclado ABNT2 interativo", textarea="Escreve alguma coisa aqui…", spatial="Som espacial", replay="Tocar prévia",
    now="Tocando:",
    f_kicker="Recursos", f_h="Pequeno por fora, caprichado por dentro.",
    f_p="Um app nativo, leve e discreto, que só faz uma coisa e faz bem feito.",
    f_photo=("Gravações reais, não síntese", "Cada switch foi gravado apertando e soltando, com som próprio para cada fileira, para o Espaço, o Enter e o Backspace."),
    f_photo_alt="Teclado mecânico branco com uma tecla removida, mostrando o switch vermelho com a haste em cruz",
    f_abnt=("Feito para o ABNT2", "O som sai do lugar da tecla: Q na esquerda, Ç e ~ na direita. Com fone, fica imersivo."),
    f_bar=("Mora na barra de menus", "Nativo em Swift, leve e instantâneo. Fica só no ícone da barra de menus, fora do Dock."),
    f_priv=("Só escuta, não guarda", "Ouve as teclas para tocar o som e mais nada. Não grava, não envia, e campos de senha nem chegam até ele."),
    f_upd=("Atualiza sozinho", "Assinado com Developer ID e notarizado. Quando sai versão nova, o TecTec avisa e instala."),
    f_var=("Nunca soa repetido", "Cada toque varia um pouco o tom, como num teclado de verdade. Dá para desligar o som ao soltar a tecla."),
    f_pack=("Seus próprios sons", "Coloque um pacote do Mechvibes ou uma pasta de sons por tecla em Pacotes personalizados › Abrir pasta de pacotes…, e ele aparece no menu. Aceita WAV, MP3, M4A, AIFF e CAF; .ogg ainda não."),
    f_oss=("Código aberto", "Licença MIT: dá para ler, mudar e mandar melhorias. Sem conta, sem anúncio e sem coleta de dados de uso. Os sons são do projeto kbsim, também MIT."),
    i_kicker="Instalar", i_h="Como colocar som de teclado mecânico no Mac", i_p="Três passos e pronto.",
    steps=[("Baixe e arraste", "Abra o DMG e arraste o TecTec para a pasta Aplicativos."),
           ("Dê a permissão", "Em Ajustes do Sistema › Privacidade e Segurança › <b>Monitoramento de Entrada</b>, ative o TecTec."),
           ("Escolha seu switch", "Clique no Ç da barra de menus e escolha. Pronto: tec, tec, tec.")],
    fin_h="Bora fazer barulho?", fin_p="Grátis, open source e feito no Brasil.",
    fin_alt="",
    foot_links=[(ALL_APPS, "Mais apps grátis"), (REPO, "GitHub"), (REPO + "/releases", "Versões"), (REPO + "/issues", "Reportar um problema")],
    fine="Sons de switches: kbsim (MIT) © Thomas Lai. Os nomes dos switches são marcas dos seus donos e aparecem só para descrever o som. Sem relação com o Klack nem com os fabricantes. Imagens ilustrativas geradas com IA.",
    hero_alt="Teclado mecânico preto com uma tecla amarela em destaque",
    decimal=",",
)

EN = dict(
    lang="en", path="en/", base="../", dev="Developed by", other="../", other_label="Português", other_hreflang="pt-BR",
    title="Free mechanical keyboard sounds for Mac | TecTec",
    og_locale="en_US", og_locale_alt="pt_BR", og_img="og-en.jpg", og_alt="TecTec: Every key, a satisfying tec. Dark mechanical keyboard with one yellow key in focus",
    desc="Hear a real mechanical keyboard as you type on your Mac. 13 switches, free, open source, and nothing you type is stored. Try it in your browser.",
    faq_k="FAQ", faq_h="Frequently asked questions",
    faq=[("Is TecTec a free alternative to Klack?", "Yes. TecTec also plays mechanical keyboard sounds on your Mac, but it is free and open source (MIT), with its own sounds from the kbsim project. Klack is a paid app sold on the Mac App Store (checked December 2026). TecTec is not affiliated with Klack or its developer.", ("Klack on the Mac App Store", "https://apps.apple.com/us/app/klack/id6446206067")),
         ("Is it really free?", "Yes. No trial, no subscription, no ads and no in-app purchases. The code is on GitHub under the MIT license.", None),
         ("Does TecTec record what I type?", "No. It only notices which key was pressed so it can play that key’s sound, and it stores and sends nothing. That is why macOS asks for the Input Monitoring permission. Password fields never reach the app (macOS Secure Input), and the code is open for anyone to check.", None),
         ("Which mechanical keyboard sounds are included?", SOUNDS_EN, None),
         ("Does it work with my MacBook keyboard and layout?", "Yes, with any keyboard, built-in or external. It is tuned for the Brazilian ABNT2 layout, and the spatial sound uses each key’s physical position on the ABNT2 map, which is nearly the same on other layouts.", None),
         ("Which Macs does it support?", "macOS 13 or later, on Apple silicon and Intel Macs.", None),
         ("Is the app in English?", "Yes, since version 1.0.6. Macs set to Portuguese show it in Brazilian Portuguese.", None)],
    skip="Skip to content",
    nav=[("#testar", "Try it"), ("#recursos", "Features"), ("#instalar", "Install"), ("#faq", "FAQ")],
    download="Download",
    eyebrow="Free & open source · macOS 13 or later · In English and Portuguese",
    h1="Every key, a satisfying <em>tec</em>.", h1_sub="Free mechanical keyboard sounds for Mac.",
    lead="TecTec is a menu bar app that plays a real mechanical switch on every key you press. 13 recorded switches, spatial sound that follows the key’s position, and nothing you type is stored.",
    cta="Download for Mac", cta2="View on GitHub",
    meta='Version <span data-version>{v}</span> · <span data-size>{s}</span> · Apple silicon &amp; Intel · Signed &amp; notarized · by <a href="https://github.com/rafabittt">rafabittt</a>',
    hint="Psst: press any key.",
    types={"linear": "Linear", "tactile": "Tactile", "clicky": "Clicky", "special": "Classics"},
    menu_on="Sounds on", menu_upd="Check for Updates…", menu_quit="Quit",
    menu_alt="TecTec’s menu bar menu. Click a switch to hear it.",
    p_kicker="Try it", p_h="Type. Listen. Pick yours.",
    p_p="13 real switches, recorded pressing and releasing. Press any key, or tap the keyboard below, and change the switch to compare. With headphones on, notice how Q sounds on the left and the right-hand keys on the right.",
    board_label="Interactive keyboard", textarea="Type something here…", spatial="Spatial sound", replay="Play preview",
    now="Now playing:",
    f_kicker="Features", f_h="Small on the outside, crafted on the inside.",
    f_p="A native, light, quiet app that does one thing and does it well.",
    f_photo=("Real recordings, not synthesis", "Every switch was recorded pressing and releasing, with its own sound for each row, Space, Enter and Backspace."),
    f_photo_alt="White mechanical keyboard with one keycap removed, showing a red switch with its cross stem",
    f_abnt=("Sound with a position", "The sound comes from where the key is: Q on the left, Enter on the right. Made for the Brazilian ABNT2 layout, too."),
    f_bar=("Lives in the menu bar", "Native Swift, light and instant. Just an icon in the menu bar, out of your Dock."),
    f_priv=("Listens, never keeps", "It hears keys to play a sound and nothing else. Nothing is recorded or sent, and password fields never reach it."),
    f_upd=("Updates itself", "Signed with a Developer ID and notarized. When a new version ships, TecTec tells you and installs it."),
    f_var=("Never sounds repetitive", "Every press varies the pitch a little, like a real keyboard. Release sounds can be turned off."),
    f_pack=("Bring your own sounds", "Drop a Mechvibes pack or a folder of per-key sounds into the packs folder (in the menu: Custom Packs › Open Packs Folder…) and it shows up in the menu. WAV, MP3, M4A, AIFF and CAF; .ogg isn’t supported yet."),
    f_oss=("Open source", "MIT licensed: read it, change it and send improvements. No account, no ads and no usage data collected. The sounds come from the kbsim project, also MIT."),
    i_kicker="Install", i_h="How to get mechanical keyboard sounds on your Mac", i_p="Three steps and you’re done.",
    steps=[("Download and drag", "Open the DMG and drag TecTec to Applications."),
           ("Grant permission", "In System Settings › Privacy &amp; Security › <b>Input Monitoring</b>, turn TecTec on."),
           ("Pick your switch", "Click the Ç in the menu bar and choose. That’s it: tec, tec, tec.")],
    fin_h="Ready to make some noise?", fin_p="Free, open source and made in Brazil.",
    fin_alt="",
    foot_links=[(ALL_APPS, "More free apps"), (REPO, "GitHub"), (REPO + "/releases", "Releases"), (REPO + "/issues", "Report an issue")],
    fine="Switch sounds: kbsim (MIT) © Thomas Lai. Switch names are trademarks of their owners and appear only to describe the sound. Not affiliated with Klack or any manufacturer. Illustrative images generated with AI.",
    hero_alt="Black mechanical keyboard with one yellow key in focus",
    decimal=".",
)

e = html.escape


def page(L):
    b = L["base"]
    pt = L["lang"] == "pt-BR"
    url = SITE + L["path"]
    meta = L["meta"].format(v=VERSION, s=SIZE if pt else SIZE.replace(",", "."))
    switches = [{"id": i, "name": n, "type": t, "sound": (d_pt if pt else d_en)} for i, n, t, d_pt, d_en in SWITCHES]
    files = {}
    for i, *_ in SWITCHES:
        d = os.path.join(OUT, "sounds", i)
        files[i] = sorted(f"{sub}/{f[:-4]}" for sub in ("press", "release") for f in os.listdir(os.path.join(d, sub)) if f.endswith(".mp3"))
    data = {"repo": REPO_SLUG, "sounds": b + "sounds/", "defaultSwitch": DEFAULT, "decimal": L["decimal"], "files": files,
            "switches": switches, "t": {"now": L["now"]}}

    nav_links = "".join(f'<a href="{h}">{e(t)}</a>' for h, t in L["nav"])

    # menu de mentira (o app de verdade, em HTML)
    menu = []
    for t in ["linear", "tactile", "clicky", "special"]:
        menu.append(f'<div class="mh">{e(L["types"][t])}</div>')
        for s in switches:
            if s["type"] == t:
                menu.append(f'<button type="button" aria-pressed="false" data-switch="{s["id"]}">{e(s["name"])}</button>')
    menu_html = (f'<div class="menu-mock" role="group" aria-label="{e(L["menu_alt"])}">'
                 f'<span class="anchor" aria-hidden="true"><img src="{b}assets/favicon.png" alt=""></span>'
                 + "".join(menu) +
                 f'<hr><button type="button" data-preview>{e(L["replay"])}</button>'
                 f'<button type="button" disabled>{e(L["menu_upd"])}</button></div>')

    picker = []
    for t in ["linear", "tactile", "clicky", "special"]:
        chips = "".join(f'<button type="button" class="chip-btn" aria-pressed="false" data-switch="{s["id"]}">{e(s["name"])}</button>'
                        for s in switches if s["type"] == t)
        picker.append(f'<div class="grp" role="group" aria-label="{e(L["types"][t])}"><span>{e(L["types"][t])}</span>{chips}</div>')

    def cell(cls, icon, ttl, body, extra="", anchor=""):
        aid = f' id="{anchor}"' if anchor else ""
        return f'<div class="cell {cls} reveal"{aid}>{icon}<h3>{e(ttl)}</h3><p>{body}</p>{extra}</div>'

    spatial_viz = '<div class="spatial" aria-hidden="true"><b>Q</b><span></span><b>Ç</b></div>' if pt else '<div class="spatial" aria-hidden="true"><b>Q</b><span></span><b>⏎</b></div>'
    bento = (
        f'<div class="cell w4 photo reveal"><img src="{b}assets/switch.webp" alt="{e(L["f_photo_alt"])}" loading="lazy" width="1800" height="1019">'
        f'<div class="cap"><h3>{e(L["f_photo"][0])}</h3><p>{e(L["f_photo"][1])}</p></div></div>'
        + cell("", I_MAP, *L["f_abnt"], spatial_viz)
        + cell("", I_BAR, *L["f_bar"])
        + cell("", I_LOCK, *L["f_priv"])
        + cell("", I_UP, *L["f_upd"])
        + cell("", I_WAVE, *L["f_var"])
        + cell("", I_PACK, *L["f_pack"])
        + cell("", I_CODE, *L["f_oss"], f'<a class="more" href="{REPO}">{e(L["cta2"])}</a>', "open-source")
    )
    steps = "".join(f'<div class="step reveal"><h3>{e(t)}</h3><p>{d}</p></div>' for t, d in L["steps"])
    def faq_item(q, a, src):
        link = f' <a href="{src[1]}" rel="nofollow noopener">{e(src[0])}</a>' if src else ""
        return f"<details><summary>{e(q)}</summary><p>{e(a)}{link}</p></details>"
    faq = "".join(faq_item(*x) for x in L["faq"])
    ld = json.dumps({"@context": "https://schema.org", "@graph": [{
        "@type": "SoftwareApplication", "name": "TecTec", "description": L["desc"], "url": url, "inLanguage": ["pt-BR", "en"],
        "operatingSystem": "macOS 13 or later", "applicationCategory": "UtilitiesApplication", "isAccessibleForFree": True,
        "offers": {"@type": "Offer", "price": "0", "priceCurrency": "USD"}, "downloadUrl": LATEST, "softwareVersion": VERSION,
        "license": "https://opensource.org/licenses/MIT", "sameAs": REPO, "featureList": [L[k][0] for k in ("f_photo", "f_abnt", "f_bar", "f_priv", "f_pack", "f_oss")], "image": SITE + "assets/" + L["og_img"],
        "author": {"@type": "Person", "name": "Rafael Bittencourt", "alternateName": "rafabittt", "url": "https://github.com/rafabittt"},
    }, {
        "@type": "FAQPage", "inLanguage": L["lang"],
        "mainEntity": [{"@type": "Question", "name": q, "acceptedAnswer": {"@type": "Answer", "text": a}} for q, a, _ in L["faq"]],
    }]}, ensure_ascii=False)
    foot = " · ".join(f'<a href="{h}">{e(t)}</a>' for h, t in L["foot_links"])

    return f"""<!doctype html>
<html lang="{L['lang']}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>{e(L['title'])}</title>
<meta name="description" content="{e(L['desc'])}">
<meta name="theme-color" content="#08080a">
<link rel="canonical" href="{url}">
<link rel="alternate" hreflang="pt-BR" href="{SITE}">
<link rel="alternate" hreflang="en" href="{SITE}en/">
<link rel="alternate" hreflang="x-default" href="{SITE}en/">
<meta property="og:type" content="website">
<meta property="og:site_name" content="TecTec">
<meta property="og:locale" content="{L['og_locale']}"><meta property="og:locale:alternate" content="{L['og_locale_alt']}">
<meta property="og:title" content="{e(L['title'])}">
<meta property="og:description" content="{e(L['desc'])}">
<meta property="og:url" content="{url}">
<meta property="og:image" content="{SITE}assets/{L['og_img']}">
<meta property="og:image:width" content="1200"><meta property="og:image:height" content="630">
<meta property="og:image:alt" content="{e(L['og_alt'])}">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="{e(L['title'])}">
<meta name="twitter:description" content="{e(L['desc'])}">
<meta name="twitter:image" content="{SITE}assets/{L['og_img']}">
<link rel="icon" href="{b}assets/favicon.png">
<link rel="apple-touch-icon" href="{b}assets/icon-180.png">
<link rel="preload" as="image" href="{b}assets/hero.webp">
<script>document.documentElement.classList.add("js")</script>
<link rel="stylesheet" href="{b}assets/site.css">
<script type="application/ld+json">{ld}</script>
</head>
<body>
<a class="skip" href="#main">{e(L['skip'])}</a>
<nav class="nav" aria-label="TecTec">
  <a class="brand" href="{b if b else './'}"><img src="{b}assets/icon-180.png" alt="" width="28" height="28">TecTec</a>
  <div class="links">{nav_links}</div>
  <a class="lang" href="{L['other']}" hreflang="{L['other_hreflang']}" lang="{L['other_hreflang']}">{L['other_label']}</a>
  <a class="btn btn-ghost btn-sm stars" href="{REPO}" hidden>{STAR}<span data-stars></span></a>
  <a class="btn btn-primary btn-sm" href="{LATEST}" data-download>{e(L['download'])}</a>
</nav>

<main id="main">
<header class="hero">
  <div class="hero-bg"><img src="{b}assets/hero.webp" alt="{e(L['hero_alt'])}" width="1800" height="1019" fetchpriority="high"></div>
  <div class="wrap">
    <div class="hero-in">
      <span class="eyebrow"><span class="dot" aria-hidden="true"></span>{e(L['eyebrow'])}</span>
      <h1>{L['h1']} <span class="sub">{e(L['h1_sub'])}</span></h1>
      <p class="lead">{e(L['lead'])}</p>
      <div class="ctas">
        <a class="btn btn-primary" href="{LATEST}" data-download>{APPLE}{e(L['cta'])}</a>
        <a class="btn btn-ghost" href="{REPO}">{GITHUB}{e(L['cta2'])}</a>
      </div>
      <p class="meta">{meta}</p>
      <p class="hint">{L['hint']}</p>
    </div>
  </div>
  {menu_html}
</header>

<section class="play" id="testar">
  <div class="wrap">
    <div class="head center reveal">
      <span class="kicker">{e(L['p_kicker'])}</span>
      <h2>{e(L['p_h'])}</h2>
      <p>{e(L['p_p'])}</p>
    </div>
    <div class="picker" id="switches">{''.join(picker)}</div>
    <p class="now" id="now" aria-live="polite"></p>
    <div class="board" id="board" role="group" aria-label="{e(L['board_label'])}"></div>
    <div class="play-tools">
      <textarea rows="1" placeholder="{e(L['textarea'])}" aria-label="{e(L['textarea'])}"></textarea>
      <label class="toggle"><input type="checkbox" id="spatial" checked> {e(L['spatial'])}</label>
      <button type="button" class="btn btn-ghost btn-sm" data-preview>{PLAY} {e(L['replay'])}</button>
    </div>
  </div>
</section>

<section id="recursos">
  <div class="wrap">
    <div class="head reveal">
      <span class="kicker">{e(L['f_kicker'])}</span>
      <h2>{e(L['f_h'])}</h2>
      <p>{e(L['f_p'])}</p>
    </div>
    <div class="bento">{bento}</div>
  </div>
</section>

<section id="instalar">
  <div class="wrap">
    <div class="head reveal">
      <span class="kicker">{e(L['i_kicker'])}</span>
      <h2>{e(L['i_h'])}</h2>
      <p>{e(L['i_p'])}</p>
    </div>
    <div class="steps">{steps}</div>
  </div>
</section>

<section id="faq">
  <div class="wrap faq">
    <div class="head center reveal">
      <span class="kicker">{e(L['faq_k'])}</span>
      <h2>{e(L['faq_h'])}</h2>
    </div>
    {faq}
  </div>
</section>

<section class="final">
  <div class="bg" aria-hidden="true"><img src="{b}assets/cta.webp" alt="" width="1800" height="1019" loading="lazy"></div>
  <div class="wrap">
    <img class="icon" src="{b}assets/icon-512.png" alt="" width="104" height="104" loading="lazy">
    <h2>{e(L['fin_h'])}</h2>
    <p>{e(L['fin_p'])}</p>
    <div class="ctas">
      <a class="btn btn-primary" href="{LATEST}" data-download>{APPLE}{e(L['cta'])}</a>
      <a class="btn btn-ghost" href="{REPO}">{GITHUB}GitHub</a>
    </div>
    <p class="meta">{meta}</p>
  </div>
</section>
</main>

<footer>
  <div class="wrap">
    <span>© 2026 TecTec · {L['dev']} <a href="https://github.com/rafabittt">Rafael Bittencourt (@rafabittt)</a> · MIT · {foot}</span>
    <span class="fine">{e(L['fine'])}</span>
  </div>
</footer>
<script type="application/json" id="data">{json.dumps(data, ensure_ascii=False)}</script>
<script src="{b}assets/site.js" defer></script>
</body>
</html>
"""


def main():
    os.makedirs(os.path.join(OUT, "en"), exist_ok=True)
    for L in (PT, EN):
        with open(os.path.join(OUT, L["path"], "index.html"), "w") as f:
            f.write(page(L))
    alts = "".join(f'<xhtml:link rel="alternate" hreflang="{h}" href="{SITE}{p}"/>' for h, p in (("pt-BR", ""), ("en", "en/"), ("x-default", "en/")))
    with open(os.path.join(OUT, "sitemap.xml"), "w") as f:
        f.write(f'<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n'
                f'  <url><loc>{SITE}</loc><lastmod>{LASTMOD}</lastmod>{alts}</url>\n  <url><loc>{SITE}en/</loc><lastmod>{LASTMOD}</lastmod>{alts}</url>\n</urlset>\n')
    with open(os.path.join(OUT, "robots.txt"), "w") as f:
        f.write(f"User-agent: *\nAllow: /\nSitemap: {SITE}sitemap.xml\n")
    open(os.path.join(OUT, ".nojekyll"), "w").close()
    print("✓ docs/index.html, docs/en/index.html")


if __name__ == "__main__":
    main()
