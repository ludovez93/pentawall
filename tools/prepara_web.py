"""prepara_web.py <cartella dell'esportazione> [--senza-modelli <cartella di un'altra esportazione>] [--tutto-dentro]

Completa la pagina web dopo che Godot l'ha esportata: accanto a `index.html` (che viene da `web/pagina.html`) mette il nostro
operaio di servizio, le immagini del caricamento, il carattere e la pagina delle misure; poi controlla che ci sia tutto.
Lo usa la lavorazione su GitHub (`.github/workflows/web.yml`), e chi prova sul PC.

`--senza-modelli`: sul PC di lavoro i modelli di esportazione web non ci sono. Si esporta solo il pacchetto
(`godot --headless --path . --export-pack Web <cartella>/index.pck`) e il motore si prende da un'altra esportazione, fatta
con la stessa versione di Godot: qui si riempie `web/pagina.html` come farebbe l'esportazione vera.

Le mappe a parte (`tools/pacchetto.gd` le scrive nella stessa cartella, dopo l'esportazione) si controllano qui, e il loro elenco
finisce nella pagina. `--tutto-dentro`: nell'esportazione «Web di prova» stanno nel pacchetto principale, e l'elenco resta vuoto.
"""
import glob, hashlib, json, os, re, shutil, sys

QUI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAPPE = ["palestra", "paese", "castellone", "castello"]
A_PARTE = ["castellone", "castello"]
TETTO = 60 * 1000 * 1000  # GitHub si ferma a 100 MB per file
IN_TUTTO = 100 * 1000 * 1000  # quanto si puo' far scaricare per una mappa sola


def copia(da, dove, nome=None):
    shutil.copyfile(os.path.join(QUI, da), os.path.join(dove, nome or os.path.basename(da)))


def come_l_esportazione(dove, altra):
    """La pagina riempita a mano, e il motore e i file che non cambiano presi dall'altra esportazione."""
    impostazioni = open(os.path.join(QUI, "project.godot"), encoding="utf-8").read()
    titolo = re.search(r'config/name="(.*?)"', impostazioni).group(1)
    vecchia = open(os.path.join(altra, "index.html"), encoding="utf-8").read()
    config = json.loads(re.search(r"(?:GODOT_CONFIG|CONFIG) = (\{.*?\});", vecchia).group(1))
    config["fileSizes"] = {f: os.path.getsize(os.path.join(dove if f == "index.pck" else altra, f)) for f in ("index.pck", "index.wasm")}
    config["serviceWorker"] = "index.service.worker.js"
    testa = ('<link id="-gd-engine-icon" rel="icon" type="image/png" href="index.icon.png" />\n'
             '<link rel="apple-touch-icon" href="index.apple-touch-icon.png"/>\n<link rel="manifest" href="index.manifest.json">\n')
    pagina = open(os.path.join(QUI, "web/pagina.html"), encoding="utf-8").read()
    for chiave, valore in {"$GODOT_PROJECT_NAME": titolo, "$GODOT_HEAD_INCLUDE": testa, "$GODOT_THREADS_ENABLED": "false",
                           "$GODOT_CONFIG": json.dumps(config, separators=(",", ":")), "$GODOT_URL": "index.js"}.items():
        pagina = pagina.replace(chiave, valore)
    open(os.path.join(dove, "index.html"), "w", encoding="utf-8", newline="\n").write(pagina)
    for f in ("index.js", "index.wasm", "index.audio.worklet.js", "index.audio.position.worklet.js", "index.png", "index.icon.png",
              "index.apple-touch-icon.png", "index.144x144.png", "index.180x180.png", "index.512x512.png", "index.manifest.json"):
        shutil.copyfile(os.path.join(altra, f), os.path.join(dove, f))
    copia("web/senza_rete.html", dove, "index.offline.html")


def le_mappe_a_parte(dove):
    """L'elenco per la pagina e quello che non va. Una mappa ha più file: il nome di ognuno è la chiave, il gruppo e l'inizio della sua impronta."""
    elenco, guai = {}, []
    for mappa in A_PARTE:
        trovati = sorted(glob.glob(os.path.join(glob.escape(dove), mappa + "-*.pck")), key=lambda f: ("materie" not in f, f))
        if not trovati:
            guai.append("i file a parte di «%s» (si fanno con tools/pacchetto.gd)" % mappa)
        elenco[mappa] = []
        for f in trovati:
            file, dati = os.path.basename(f), open(f, "rb").read()
            impronta = hashlib.sha256(dati).hexdigest()[:12]
            if not file.endswith("-%s.pck" % impronta):
                guai.append("l'impronta giusta nel nome di " + file)
            if len(dati) > TETTO:
                guai.append("spazio per %s: pesa %.0f MB, il tetto è %.0f" % (file, len(dati) / 1e6, TETTO / 1e6))
            elenco[mappa].append({"file": file, "peso": len(dati), "impronta": impronta})
        if sum(q["peso"] for q in elenco[mappa]) > IN_TUTTO:
            guai.append("spazio per «%s»: in tutto pesa %.0f MB, il tetto è %.0f" % (mappa, sum(q["peso"] for q in elenco[mappa]) / 1e6, IN_TUTTO / 1e6))
    return elenco, guai


def main():
    dove = sys.argv[1]
    if "--senza-modelli" in sys.argv:
        come_l_esportazione(dove, sys.argv[sys.argv.index("--senza-modelli") + 1])
    # Quello di Godot serve prima la copia che ha: una versione appena pubblicata arriverebbe solo al secondo avvio.
    copia("tools/pwa_service_worker.js", dove, "index.service.worker.js")
    copia("web/VisieraSans.woff", dove)
    copia("tools/misure.html", dove)
    for mappa in MAPPE:
        copia("web/lente_%s.webp" % mappa, dove)
        for strato in ("casco", "stanza"):
            copia("assets/visiera/%s_%s.webp" % (strato, mappa), dove)

    a_parte, guai = ({}, []) if "--tutto-dentro" in sys.argv else le_mappe_a_parte(dove)
    pagina = open(os.path.join(dove, "index.html"), encoding="utf-8").read()
    pagina, scritto = re.subn(r"const PACCHETTI = \{.*\};\n", lambda _: "const PACCHETTI = %s;\n" % json.dumps(a_parte), pagina)
    open(os.path.join(dove, "index.html"), "w", encoding="utf-8", newline="\n").write(pagina)
    if scritto != 1:
        guai.append("il posto per l'elenco delle mappe a parte nella pagina")

    manca = [f for f in ("index.html", "index.js", "index.wasm", "index.pck", "index.manifest.json", "index.offline.html",
                         "index.apple-touch-icon.png", "index.144x144.png", "index.180x180.png", "index.512x512.png")
             if not os.path.isfile(os.path.join(dove, f))] + guai
    for pezzo in ('rel="manifest"', "serviceWorker.register", "apple-mobile-web-app-capable", "pwPronto", 'lang="it"'):
        if pezzo not in pagina:
            manca.append("«%s» nella pagina" % pezzo)
    if "$GODOT" in pagina:
        manca.append("una parola col dollaro ancora da riempire")
    if "Non c’è connessione" not in open(os.path.join(dove, "index.offline.html"), encoding="utf-8").read():
        manca.append("la nostra pagina senza rete")
    if json.load(open(os.path.join(dove, "index.manifest.json"), encoding="utf-8")).get("display") != "fullscreen":
        manca.append("lo schermo intero nel manifesto")
    if manca:
        print("NO, manca: " + ", ".join(manca))
        sys.exit(1)
    print("la pagina è completa: %d file, pacchetto da %d byte" % (len(os.listdir(dove)), os.path.getsize(os.path.join(dove, "index.pck"))))
    for mappa in a_parte:
        print("a parte: %s, %.1f MB in %d file" % (mappa, sum(p["peso"] for p in a_parte[mappa]) / 1e6, len(a_parte[mappa])))


main()
