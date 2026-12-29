# Materiale di terzi dentro `assets/`

Tutto libero, verificato all'origine il 12/09/2026 e il 03/10/2026 (i suoni). Niente qui dentro viene dal gioco del 1999. Nessun file chiede il credito; gli autori sono nominati per correttezza.

Il 25/12/2026 (tappa 17, blocco 0) se ne sono andati con le varianti dell'aspetto i corpi umani, i capelli e le animazioni di
Quaternius, le maschere della divisa e quattro superfici di ambientCG: si ritrovano nella storia, commit `f96dbca`. Lo stesso giorno,
col vestito cotto della mappa di oggi (tappa 18, passo 3), il pubblico di Quaternius, la lamiera di ambientCG e le grafiche dei muri: commit `c4fccd2`. Il 26/12/2026 (tappa 20) sono
usciti Russo One, Bebas Neue e Barlow Condensed: tutto il gioco scrive con un carattere solo.

**Queste righe si leggono anche nel gioco** (Impostazioni, Informazioni, Licenze: `VisieraLicenze`), senza date e senza quello che è nostro.

Il 26/12/2026 (tappa 19, passo S3) sono usciti i pupazzi: corpi e animazioni di Kenney «Mini Characters», coi nostri caschi e il
nostro blaster di allora: commit `4956d01`.

| Cartella | Cosa | Autore | Licenza | Origine |
|---|---|---|---|---|
| `models/umani/umano-*.glb`, `umano-*.png`, `lanciadardi.glb` | i sei concorrenti umani: corpo di base, pesi delle ossa e scheletro di MakeHuman/MPFB; la forma del passo viene dalle corse di Quaternius, eliminazione ed esultanza da Mesh2Motion; tuta, casco, protezioni, lanciadardi, colori, salti, balzi e tutte le direzioni di corsa sono nostri | MakeHuman Community; Quaternius («Universal Animation Library», Standard, presa sotto CC0); Mesh2Motion (Scott Petrovic) | CC0 1.0 | makehumancommunity.org · quaternius.com · github.com/Mesh2Motion/mesh2motion-app · 26/12/2026 |
| `models/umani/riflesso.png`, `umano*.gdshader` | il cielo e i tetti che si specchiano in visiere e caschi: una fotografia piccola della nostra piazza (le superfici sono le stesse del PAESE) | nostri | — | 26/12/2026 |
| `visiera/VisieraSans.ttf`, col testo della licenza accanto in `OFL-VisieraSans.txt` | carattere dell'interfaccia e delle insegne (dal 26/12/2026): **Mona Sans** variabile, ridotto (`tappa20/partita-chiara/attrezzi/fai_carattere.py`) ai caratteri e agli assi che servono e rinominato, come chiede la licenza (nome riservato «Mona») | The Mona Sans Project Authors (GitHub, Degarism Studio) | SIL OFL 1.1 | github.com/github/mona-sans |
| `visiera/*.webp` | i caschi dei sei, il riflesso delle mappe e il muro dell'interfaccia «La visiera» | nostri | — | resi in Blender da modelli nostri, `tappa20/menu-2/attrezzi/strati.py`, `tappa19/attrezzi-s3/menu/`, 26/12/2026 |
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
| `giocattolo/tappeto.png` | i tappetini a incastro | nostri | — | `tools/prepara_tappeti.py`, 05/10/2026 |
| `arene/vestiti/*`, `giocattolo/cotto*.gdshader*` | le forme gonfie dei posti con la luce cotta dentro, l'immagine della luce dei pavimenti e gli shader che le disegnano | nostri | — | `tools/esporta_vestito.gd` e `tools/esporta_arena.gd`, `cuoci_posto.py` e `cuoci_arena.py` (Blender), `tools/monta_vestito.gd`, 25/12/2026. La luce del cielo viene da `cielo/cielo_giorno.jpg`, qui sopra |
| `paese/superfici.res` | le fotografie del PAESE: selciato, pietre, intonaci, legni, tegole, ardesia, lastre, prato, ghiaia, fondo del fiume, lino, foglie, fiori, botte, lampione | Poly Haven (cobblestone_floor_08 e _04, sandstone_blocks_08, painted_plaster_wall, damaged_plaster, rough_plaster_broken, medieval_blocks_05, yellow_stone_wall, worn_rock_natural_01, clay_roof_tiles_02, roof_09, roof_slates_03, rough_wood, old_planks_02, distressed_painted_planks, leafy_grass, rough_linen, ganges_river_pebbles; le foglie di island_tree_01, periwinkle_plant e grass_medium_01; botte e lampione di wine_barrel_01 e street_lamp_01) e ambientCG (LeafSet029, l'edera), con luci e colori rifatti da noi; vetri e acqua sono nostri | CC0 1.0 | polyhaven.com/license · docs.ambientcg.com/license · `superfici_reali.py`, `strati_s1.py`, 26/12/2026 |
| `cielo/cielo_paese.jpg` | il cielo del PAESE | Greg Zaal e Jarod Guest (Poly Haven, «Kloofendal 48d Partly Cloudy (Pure Sky)»), coi bordi delle nuvole rifatti da noi | CC0 1.0 | polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky · `cielo_s1.py`, 26/12/2026 |
| `arene/vestiti/paese_*`, `paese/*.gdshader*` | IL PAESE: case, torre, mercato, cantina, tetti, scale, ponte, alberi, bancarelle, sponde e la luce cotta dentro | nostri; botte e lampione da Poly Haven (wine_barrel_01, street_lamp_01), i sassi da Quaternius («Stylized Nature MegaKit») | CC0 1.0 | polyhaven.com · quaternius.com · `fai_grande.py`, `vesti_grande.py`, `cuoci_grande.py` (Blender), `impacca_grande.py`, `tools/monta_stampi.gd`, 26/12/2026 |
| `castello/colori.res`, `castello/rilievi.res` | le materie del CASTELLO: pietre, terra, ghiaia, erba, legni, ferro, ardesia, lino, iuta, foglie | Poly Haven (worn_rock_natural_01, rock_boulder_dry, medieval_blocks_03, broken_wall, dry_mud_field_001, rocky_trail, leafy_grass, withered_grass, weathered_brown_planks, old_planks_02, rough_wood, rusty_metal_04, roof_slates_03, rough_linen, hessian_230, mossy_rock, island_tree_01) e, dai modelli, kite_shield, wooden_barrels_01, wooden_bucket_02, wooden_crate_02, wooden_ladder, wooden_axe_03, weed_plant_02; lo stendardo è nostro | CC0 1.0 | polyhaven.com, 26/12/2026 |
| `castello/forme.res`, `castello/sole-*.res`, `castello/macchie.res`, `castello/*.gdshader*` | IL CASTELLO: conci, mura, terra, erba, la luce cotta e la mappa del sole | nostri; scudo, secchio, cassa, ascia e resti di botte dai modelli Poly Haven della riga sopra | CC0 1.0 dove non nostri | 26/12/2026 |
| `castello24/castellone/materie.res`, `foglie.res` | le materie del CASTELLO GRANDE: conci, terra, lastre, legni, tegole, intonaco, selciato, ferro, stoffe, foglie | le stesse fotografie Poly Haven del CASTELLO, qui sopra, più roof_09, rough_plaster_broken e cobblestone_floor_08 | CC0 1.0 | polyhaven.com, 29/12/2026 |
| `castello24/castellone/forme*.res`, `luce.res`, `sole-*.res` | IL CASTELLO GRANDE: mura, stanze, case, mobili, teli, la luce cotta e la mappa del sole | nostri; scudi, secchi, casse, botti, scale, asce e piante dai modelli Poly Haven del CASTELLO | CC0 1.0 dove non nostri | 29/12/2026 |
| `castello24/divise/*` | i quattro concorrenti in più del CASTELLO GRANDE: il corpo di quattro dei sei, qui sopra, coi caschi, i colori e le targhe rifatti da noi | MakeHuman Community; Quaternius; Mesh2Motion; il resto è nostro | come i sei | 29/12/2026 |
| `cielo/cielo_castello.jpg` | il cielo del CASTELLO | Greg Zaal e Jarod Guest (Poly Haven, «Kloofendal 48d Partly Cloudy (Pure Sky)»), ruotato e ritoccato da noi | CC0 1.0 | polyhaven.com/a/kloofendal_48d_partly_cloudy_puresky |
| `effetti/colpi.png` | scoppi, pezzi di gomma e palline dei colpi | nostri | — | `tools/prepara_colpi.py`, 25/12/2026 |
| `visiera/avvio.png` | l'immagine che il motore mostra mentre si accende: scattata dentro il gioco | nostra | — | 26/12/2026 |
| `web/*` (fuori dal pacchetto) | la pagina, e le lenti accese per il suo caricamento | nostre | — | 26/12/2026 |

CC0 non chiede nemmeno il credito: gli autori restano nominati qui per correttezza.
L'OFL chiede che i caratteri restino sotto la stessa licenza se ridistribuiti da soli: dentro
un gioco si usano senza altri obblighi.
