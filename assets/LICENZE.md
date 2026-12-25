# Materiale di terzi dentro `assets/`

Tutto libero, verificato all'origine il 12/09/2026 e il 03/10/2026 (i suoni). Niente qui dentro viene dal gioco del 1999. Nessun file chiede il credito; gli autori sono nominati per correttezza.

Il 25/12/2026 (tappa 17, blocco 0) se ne sono andati con le varianti dell'aspetto i corpi umani, i capelli e le animazioni di
Quaternius, le maschere della divisa e quattro superfici di ambientCG: si ritrovano nella storia, commit `f96dbca`.

| Cartella | Cosa | Autore | Licenza | Origine |
|---|---|---|---|---|
| `models/caschi/casco-*.glb` | i sei concorrenti: corpo, scheletro e animazioni di Kenney; casco, divisa, zaino e texture nostri | Kenney «Mini Characters», ritoccati da noi | CC0 1.0 | kenney.nl/assets/mini-characters · 25/12/2026 |
| `models/caschi/blaster.glb`, `models/caschi/divise.tres`, `models/caschi/Textures/divise.png` | il blaster, il materiale e la texture comune | nostri | — | 25/12/2026 |
| `materials/ambientcg/MetalPlates006/*` | la lamiera del tabellone, a 1K (colore e rugosità) | ambientCG | CC0 1.0 | ambientcg.com/view?id=MetalPlates006 |
| `font/RussoOne-Regular.ttf` | carattere dei titoli e delle insegne | Jovanny Lemonad | SIL OFL 1.1 | fonts.google.com/specimen/Russo+One |
| `font/Exo2.ttf` | carattere dei testi (variabile in peso) | Natanael Gama | SIL OFL 1.1 | fonts.google.com/specimen/Exo+2 |
| `font/BebasNeue-Regular.ttf` | carattere delle cifre e dei titoli dell'interfaccia (dal 25/10/2026) | Ryoichi Tsunekawa, Dharma Type | SIL OFL 1.1 | fonts.google.com/specimen/Bebas+Neue |
| `font/BarlowCondensed-SemiBold.ttf` | carattere dei testi dell'interfaccia (dal 25/10/2026) | Jeremy Tribby | SIL OFL 1.1 | fonts.google.com/specimen/Barlow+Condensed |
| `models/quaternius/pubblico/*.fbx` | il pubblico: persone sedute e che esultano, più quattro pettinature | Quaternius «Background Posed Humans» | CC0 1.0 | quaternius.com/packs/backgroundposedhumans.html |
| `materials/pubblico.gdshader` | colori e tifo del pubblico | nostro | — | — |
| `ui/*.svg` | le icone dei pulsanti (fuoco, salto, uscita) | nostre | — | disegnate il 03/10/2026 |
| `ui/faccia_*.png` | le sei facce della striscia sotto la parola grande: fotografie dei nostri personaggi (i corpi di Kenney, CC0) | nostre | — | `tools/scatti_facce.gd`, 15/11/2026 |
| `audio/sparo.ogg` | scatto di un blaster giocattolo vero + scoppio + tonfo, sommati | qubodup (OpenGameArt «Toy Double Barrel Shotgun Sounds»), «Pop Effect Sounds» (OpenGameArt), Kenney «Impact Sounds» | CC0 1.0 | opengameart.org/content/toy-double-barrel-shotgun-sounds · opengameart.org/content/pop-effect-sounds · kenney.nl/assets/impact-sounds |
| `audio/rimbalzo.ogg`, `incassato.ogg`, `passo_0…4.ogg` | «tock» di legno, tonfo sordo, passi su parquet | Kenney «Impact Sounds» | CC0 1.0 | kenney.nl/assets/impact-sounds |
| `audio/colpo.ogg` | pugno pieno + «ding» di vetro | Kenney «Impact Sounds» e «Interface Sounds» | CC0 1.0 | kenney.nl/assets/impact-sounds · kenney.nl/assets/interface-sounds |
| `audio/ricomparsa.ogg`, `salto.ogg`, `potenziamento.ogg`, `potenziamento_fine.ogg` | effetti digitali | Kenney «Digital Audio» | CC0 1.0 | kenney.nl/assets/digital-audio |
| `audio/atterraggio.ogg` | atterraggio da salto | MentalSanityOff, ripubblicato da qubodup (OpenGameArt «Jump Landing Sound») | CC0 1.0 | opengameart.org/content/jump-landing-sound |
| `audio/conto_*.ogg`, `via.ogg`, `voce_*.ogg` | la voce dell'annunciatore (in inglese) | Kenney «Voiceover Pack» | CC0 1.0 | kenney.nl/assets/voiceover-pack |
| `audio/tocco.ogg`, `podio.ogg` | interfaccia | Kenney «UI Audio» e «Interface Sounds» | CC0 1.0 | kenney.nl/assets/ui-audio · kenney.nl/assets/interface-sounds |
| `audio/vittoria.ogg`, `sconfitta.ogg` | jingle di fine partita | Kenney «Music Jingles» | CC0 1.0 | kenney.nl/assets/music-jingles |
| `audio/folla.ogg` | brusio di una folla grande, in loop | eguobyte (Freesound 360703, ripubblicato su Wikimedia Commons) | CC0 1.0 | commons.wikimedia.org/wiki/File:360703_eguobyte_large-crowd-medium-distance-stereo.wav |
| `audio/esultanza.ogg` | battimani e urla, i primi tre secondi e mezzo | PDSounds.org (Wikimedia Commons «Clapping hurray») | pubblico dominio | commons.wikimedia.org/wiki/File:Clapping_hurray.ogg |
| `audio/musica_*.ogg` | ingresso, partita, ultimo minuto: «Shooting Synth Hero» | (OpenGameArt «6 tracks — Shooting Synth Hero») | CC0 1.0 | opengameart.org/content/6-tracksshooting-synth-hero |
| `pwa/` | icone del gioco | nostre | — | — |
| `cielo/cielo_giorno.jpg` | il cielo dell'arena-giocattolo: dal cielo vero si prende dove stanno le nuvole, i colori sono ridipinti | Greg Zaal e Jarod Guest (Poly Haven, «Kloofendal 48d Partly Cloudy (Pure Sky)»), ridipinto da noi | CC0 1.0 | polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky · `tools/prepara_cielo.py`, 05/10/2026 |
| `giocattolo/tappeto.png`, `giocattolo/decalchi.png`, `giocattolo/decalco.gdshader` | i tappetini a incastro, le grafiche dei muri e lo shader che le incolla | nostri | — | `tools/prepara_tappeti.py`, `tools/prepara_decalchi.py` (col carattere Russo One), 05/10/2026 |
| `arene/vestiti/*`, `giocattolo/cotto*.gdshader*` | le forme gonfie dei posti con la luce cotta dentro, l'immagine della luce dei pavimenti e gli shader che le disegnano | nostri | — | `tools/esporta_vestito.gd`, `cuoci_posto.py` (Blender), `tools/monta_vestito.gd`, 25/12/2026. La luce del cielo viene da `cielo/cielo_giorno.jpg`, qui sopra |
| `effetti/colpi.png` | scoppi, pezzi di gomma e palline dei colpi | nostri | — | `tools/prepara_colpi.py`, 25/12/2026 |
| `home/*` | le foto delle mappe nella Home e l'immagine di caricamento: scattate dentro il gioco | nostre | — | `tools/foto_mappe.gd`, `tools/foto_avvio.gd`, 25/12/2026 |

CC0 non chiede nemmeno il credito: Kenney e ambientCG restano nominati qui per correttezza.
L'OFL chiede che i caratteri restino sotto la stessa licenza se ridistribuiti da soli: dentro
un gioco si usano senza altri obblighi.
