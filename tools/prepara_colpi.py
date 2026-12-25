"""Il foglio dei colpi (tappa 18, passo 5): pezzi di gomma, palline, sbuffi d'aria e scoppi.

Sedici caselle da 128, quattro per riga; le legge `Scintille` con un materiale solo.
  riga 0  quattro pezzi di gomma strappata, grigi: il colore lo dà la particella
  riga 1  pallina, pallina con la fascia (grigie); due sbuffi d'aria
  riga 2  scoppi col bordo di TU, BRACE, QUARZO, LAMPO
  riga 3  scoppi col bordo di NEBBIA, TORO, del dardo, di una sponda
Tutto disegnato qui, niente materiale altrui.  python tools/prepara_colpi.py
"""
import math, random
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageFilter

QUI = Path(__file__).resolve().parent.parent
LATO, FINO = 128, 4                       # casella, e quante volte più grande si disegna
G = LATO * FINO
FILO = (22, 20, 48)                       # il contorno scuro di tutto, blu notte
BORDI = ["1f55f2", "d3182e", "0b8a58", "ffc81c", "f25fae", "2a2733", "ff8a1e", "3dfcf2"]


def maschera():
    return Image.new("L", (G, G), 0)


def poligono_tondo(punti, raggio):
    """Un poligono con gli spigoli tondi: gonfiato, sfocato e tagliato."""
    m = maschera()
    ImageDraw.Draw(m).polygon([(x * G, y * G) for x, y in punti], fill=255)
    m = m.filter(ImageFilter.GaussianBlur(raggio * G))
    return m.point(lambda v: 255 if v > 127 else 0)


def gonfia(m, quanto):
    return m.filter(ImageFilter.GaussianBlur(quanto * G / 2)).point(lambda v: 255 if v > 12 else 0)


def sposta(m, dx, dy):
    return ImageChops.offset(m, int(dx * G), int(dy * G))


def componi(strati):
    """Strati (maschera, colore) dal fondo in su, su un fondo trasparente già del colore del filo."""
    fuori = Image.new("RGB", (G, G), FILO)
    alfa = maschera()
    for m, colore in strati:
        fuori.paste(colore, (0, 0), m)
        alfa = ImageChops.lighter(alfa, m)
    fuori.putalpha(alfa)
    return fuori.resize((LATO, LATO), Image.LANCZOS)


def gomma(punti):
    """Una scheggia spessa: faccia chiara, spigolo di luce in alto, taglio scuro in basso."""
    m = poligono_tondo(punti, 0.050)
    luce = ImageChops.subtract(m, sposta(m, 0.05, 0.07))
    taglio = ImageChops.subtract(m, sposta(m, -0.03, -0.11))
    return componi([(gonfia(m, 0.045), FILO), (m, (236, 236, 236)), (taglio, (168, 166, 178)), (luce, (255, 255, 255))])


def pallina(fascia):
    m = maschera()
    d = ImageDraw.Draw(m)
    d.ellipse([G * .12, G * .12, G * .88, G * .88], fill=255)
    ombra = ImageChops.subtract(m, sposta(m, -0.10, -0.14))
    lume = maschera()
    ImageDraw.Draw(lume).ellipse([G * .27, G * .22, G * .47, G * .40], fill=255)
    strati = [(gonfia(m, 0.045), FILO), (m, (238, 238, 238))]
    if fascia:
        f = maschera()
        ImageDraw.Draw(f).polygon([(0, G * .52), (G, G * .30), (G, G * .52), (0, G * .74)], fill=255)
        strati.append((ImageChops.multiply(f, m), (182, 182, 190)))
    return componi(strati + [(ombra, (172, 170, 182)), (lume, (255, 255, 255))])


def sbuffo(tondi):
    """Una nuvoletta d'aria piena: bianca sopra, azzurrina sotto, con un filo chiaro."""
    m = maschera()
    d = ImageDraw.Draw(m)
    for x, y, r in tondi:
        d.ellipse([(x - r) * G, (y - r) * G, (x + r) * G, (y + r) * G], fill=255)
    sotto = ImageChops.subtract(m, sposta(m, -0.04, -0.10))
    return componi([(gonfia(m, 0.030), (120, 132, 196)), (m, (248, 250, 255)), (sotto, (196, 208, 244))])


def scoppio(colore, seme):
    """Punte disuguali attorno a un cuore bianco: il colore del bordo dice di chi è il colpo."""
    caso = random.Random(seme)
    rgb = tuple(int(colore[k:k + 2], 16) for k in (0, 2, 4))
    punte = 9
    giro = [(caso.uniform(-0.13, 0.13), 0.46 if k % 2 == 0 else caso.uniform(0.33, 0.40)) for k in range(punte)]

    def stella(quota, valle):
        p = []
        for k, (storta, lungo) in enumerate(giro):
            a = math.tau * (k + storta) / punte
            b = math.tau * (k + 0.5) / punte
            p.append((0.5 + math.cos(a) * lungo * quota, 0.5 + math.sin(a) * lungo * quota))
            p.append((0.5 + math.cos(b) * valle, 0.5 + math.sin(b) * valle))
        m = maschera()
        ImageDraw.Draw(m).polygon([(x * G, y * G) for x, y in p], fill=255)
        return m

    bordo = stella(1.0, 0.25)
    return componi([(gonfia(bordo, 0.030), FILO), (bordo, rgb), (stella(0.66, 0.155), (255, 255, 255))])


caselle = [
    gomma([(.16, .40), (.36, .18), (.70, .20), (.86, .44), (.74, .74), (.42, .82), (.20, .66)]),
    gomma([(.12, .62), (.22, .30), (.52, .16), (.82, .30), (.88, .62), (.72, .72), (.62, .50), (.44, .44), (.34, .74), (.20, .80)]),
    gomma([(.10, .42), (.34, .30), (.62, .34), (.90, .24), (.90, .54), (.62, .68), (.34, .62), (.12, .74)]),
    gomma([(.30, .14), (.62, .20), (.72, .46), (.86, .74), (.62, .88), (.40, .70), (.16, .52)]),
    pallina(False), pallina(True),
    sbuffo([(.50, .46, .27), (.30, .56, .20), (.70, .58, .19), (.52, .68, .19)]),
    sbuffo([(.44, .42, .22), (.66, .50, .21), (.36, .64, .19), (.60, .70, .17)]),
] + [scoppio(c, 5 + k) for k, c in enumerate(BORDI)]

foglio = Image.new("RGBA", (LATO * 4, LATO * 4), FILO + (0,))
for k, casella in enumerate(caselle):
    foglio.paste(casella, ((k % 4) * LATO, (k // 4) * LATO))
uscita = QUI / "assets" / "effetti" / "colpi.png"
uscita.parent.mkdir(exist_ok=True)
foglio.save(uscita, optimize=True)
print(uscita, foglio.size, uscita.stat().st_size)
