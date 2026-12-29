shader_type spatial;
// **Il castello grande** (tappa 24, modo 3): muri, terra e tutto il resto in un programma solo, perché qui costa ogni pezzo mandato alla scheda (un centesimo di fotogramma l'uno), non i triangoli né i punti: con due programmi i pezzi erano il doppio.
// **Una lettura del colore, qualunque cosa sia**: tutte le materie stanno in `materie`, un blocco solo (`tappa24/attrezzi/pannelli24.py`), col sole già dentro: nella trasparenza c'è quanto sole prende quel punto
// rispetto alla superficie liscia, ombre delle fughe comprese (un mezzo è «come la liscia»). Il rilievo non si legge più.
// **I conci** (codice 3) e **la terra** (7) leggono in più `luce`, la luce della mappa a cinque centimetri: cielo e rimbalzi nel colore, e nella trasparenza quanta parte del punto è al sole. La terra la prende dall'alto (pagina 0).
// **Le cose** (blocchi, merli, legno, ferro, tele, tetti; codici 0 materia, 1 tinta unita, 2 acceso, 6 metallo): la luce del cielo sta nei vertici, l'ombra del sole viene dalla mappa vista da lui come nel castello di oggi.
// `CUSTOM0` sono quattro numeri con dentro tutto. L'ultimo è il colore. Il terzo dice chi è: sotto 256 un concio o la terra, e quel numero è strato × 8 + codice; sopra una cosa, ed è la sua normale (più 256).
// Di un concio: il posto nella luce, con la pagina nella parte intera del primo numero e quanto la faccia guarda il sole (su 127) in quella del secondo. Di una cosa: due byte della luce; strato e codice, il terzo byte, lo sporco.
// `RILIEVO_VERO` è il modo 2: sui conci il rilievo si legge a parte e risponde al sole vero, una lettura in più.
render_mode unshaded, shadows_disabled, fog_disabled, world_vertex_coords;

#include "res://assets/castello/castello24.gdshaderinc"

uniform sampler2DArray materie : filter_linear_mipmap_anisotropic, repeat_enable;
#ifdef RILIEVO_VERO
uniform sampler2DArray rilievo_vero : filter_linear_mipmap_anisotropic, repeat_disable;
#endif
uniform sampler2DArray luce : filter_linear, repeat_disable;
#ifdef RILIEVO_VERO
uniform sampler2DArray rilievo_vero : filter_linear_mipmap_anisotropic, repeat_disable;
#endif
uniform vec4 terra; // la pagina 0 della luce: angolo, e uno diviso il lato
uniform vec4 tutti_i_piedi;
uniform vec4 piedi[8];
const float PRATO = 16.0; // gli strati di `materie` dopo i conci: prato, terra battuta, ghiaia; e da diciannove in poi pietra, legno, ferro...
const float MATTONELLA = 0.3125; // uno diviso 3,2 metri
varying vec3 mondo;
varying vec4 velo; // l'aria, e il punto visto dal sole
varying vec3 forma;
varying vec4 tinta; // e quanto la faccia guarda il sole; di una cosa la materia, col segno meno se è metallo
varying vec4 posto; // nell'immagine della luce, e la pagina; di una cosa la luce nei vertici e lo sporco (sotto lo zero è tinta unita, sotto il meno uno è acceso)
varying vec2 cosa;

// Una direzione in un numero solo: due coordinate da dodici bit sull'ottaedro.
vec3 direzione(float k) {
	vec2 p = vec2(floor(k / 4096.0), 0.0);
	p.y = k - p.x * 4096.0;
	p = p / 2047.5 - 1.0;
	vec3 n = vec3(p, 1.0 - abs(p.x) - abs(p.y));
	float t = max(-n.z, 0.0);
	n.x += n.x >= 0.0 ? -t : t;
	n.y += n.y >= 0.0 ? -t : t;
	return normalize(n);
}

void vertex() {
	vec3 colore = tre(CUSTOM0.w);
	bool una_cosa = CUSTOM0.z > 255.5;
	float numero = una_cosa ? floor(CUSTOM0.y / 65536.0) : CUSTOM0.z;
	float strato = floor(numero / 8.0);
	float codice = numero - strato * 8.0;
	cosa = vec2(strato, codice);
	mondo = VERTEX;
	forma = vec3(0.0, 1.0, 0.0);
	if (una_cosa) {
		forma = direzione(CUSTOM0.z - 256.0);
		tinta = vec4(colore * colore * 1.5625, 0.0);
		posto = cotto(vec2(CUSTOM0.x, CUSTOM0.y - numero * 65536.0));
		posto.rgb = max(all_ombra(posto.rgb * posto.rgb * LUCE_MASSIMA), vec3(0.150, 0.158, 0.175)) + 0.012;
	} else if (codice < 4.0) {
		tinta = vec4(colore * colore * 1.5625, floor(CUSTOM0.y) * (2.0 / 127.0));
		posto = vec4(fract(CUSTOM0.xy), floor(CUSTOM0.x), 0.0);
	} else {
		posto = vec4((VERTEX.xz - terra.xy) * terra.zw, 0.0, 0.0);
		if (strato < 5.5) {
			vec3 k = cotto(CUSTOM0.xy).rgb;
			posto.rgb = all_ombra(k * k * LUCE_MASSIMA);
		}
		// Le macchie larghe del prato e della terra: più chiaro, più scuro.
		vec2 u = VERTEX.xz;
		float a = sin(u.x * 0.71 + 1.3 * sin(u.y * 0.53 + 0.7)) * cos(u.y * 0.83 + 1.1 * sin(u.x * 0.47)) + 0.5 * sin(u.x * 1.9 + 2.0 * cos(u.y * 1.3)) * sin(u.y * 2.3);
		tinta = vec4(clamp(colore.r + 0.16 * sin(u.x * 2.3 + 1.7 * sin(u.y * 1.1)) * sin(u.y * 2.9 + 1.3 * cos(u.x * 0.9)), 0.0, 1.0), colore.g, (0.86 + 0.20 * a) * (1.0 - 0.55 * smoothstep(0.55, 0.95, colore.b)), SOLE.y * 2.0);
	}
	velo = vec4(aria_nel_vertice(VERTEX, CAMERA_POSITION_WORLD), dot(VERTEX, SOLE_X), dot(VERTEX, SOLE_Y));
#ifdef PUNTO
	VERTEX = vec3(0.0);
#endif
}

// Sotto una suola il cielo non si vede: scuro stretto attorno al piede, che si perde in due palmi.
float appoggio(vec3 p) {
	float resta = 1.0;
	for (int i = 0; i < 8; i++) {
		vec3 d = p - piedi[i].xyz;
		float q = 1.0 + (dot(d.xz, d.xz) + 4.0 * d.y * d.y) / (piedi[i].w * piedi[i].w + 0.0001);
		resta *= 1.0 - 0.78 * step(0.01, piedi[i].w) / (q * q);
	}
	return resta;
}

void fragment() {
	float strato = floor(cosa.x + 0.5);
	float codice = floor(cosa.y + 0.5);
	bool terreno = codice > 6.5;
	// **Una lettura normale (`texture`) dentro a un ramo fa eseguire sempre tutti i rami** (misurato: un quinto del fotogramma): vuole sapere quanto cambia fra un punto e quello accanto, e chi traduce lo shader per
	// saperlo li spiana. Quindi quella del colore sta fuori, buona per tutti, e dentro ai rami il passo si dà a mano.
	float t = tinta.r * 2.0 - 1.0;
	float di_terra = tinta.g > 0.5 ? PRATO + 2.0 : PRATO + 1.0;
	vec2 u = terreno ? mondo.xz * (strato < 5.5 ? MATTONELLA * 0.5 : MATTONELLA) : UV;
#ifdef SENZA_MATERIE
	vec4 p = vec4(0.5);
#else
	vec4 p = texture(materie, vec3(u, terreno ? (t > 0.0 ? di_terra : PRATO) : strato));
#endif
	vec2 u1 = dFdx(u);
	vec2 u2 = dFdy(u);
	vec3 esce;
#ifdef COSE_NUDE
	if (codice != 3.0 && !terreno) {
		esce = tinta.rgb;
	} else
#endif
#ifdef MURI_NUDI
	if (codice == 3.0 || terreno) {
		esce = tinta.rgb;
	} else
#endif
#ifdef NUDO
	if (true) {
		esce = tinta.rgb;
	} else
#endif
	if (codice == 3.0 || terreno) {
		vec4 l;
		if (terreno && strato < 5.5) {
			l = vec4(posto.rgb, 1.0); // fuori dalle mura la luce sta nei vertici
		} else {
#ifdef SENZA_LUCE
			l = vec4(0.6);
#else
			l = textureLod(luce, posto.xyz, 0.0);
#endif
			l.rgb *= l.rgb * LUCE_MASSIMA;
			l.a = smoothstep(0.12, 0.88, l.a);
			if (l.a > 0.0) {
				l.a *= vivo(mondo, velo.zw);
			}
		}
		vec3 c = p.rgb * p.rgb;
		if (terreno) {
			// Di solito vince una materia sola; l'altra si legge solo dove le due si toccano, e lì vince quella che è più alta.
			if (abs(t) < 0.45 && strato > 5.5) {
				vec4 b = textureGrad(materie, vec3(u, t > 0.0 ? PRATO : di_terra), u1, u2);
				float chi = t + (t > 0.0 ? p.g - b.g : b.g - p.g) * 0.9; // più di zero: terra
				p = mix(p, b, smoothstep(0.14, -0.14, t > 0.0 ? chi : -chi));
				c = p.rgb * p.rgb;
			}
			c *= tinta.b;
			vec3 da = mondo - tutti_i_piedi.xyz;
			if (dot(da, da) < tutti_i_piedi.w) {
				float scuro = appoggio(mondo);
				l.rgb *= scuro;
				l.a *= 0.35 + 0.65 * scuro;
			}
		} else {
			c *= tinta.rgb;
#ifdef RILIEVO_VERO
			vec4 r = textureGrad(rilievo_vero, vec3(UV, floor(strato / 4.0)), u1, u2);
			vec3 n = normalize(cross(dFdy(mondo), dFdx(mondo)));
			vec3 lungo = normalize(vec3(n.z, 0.0, -n.x) + vec3(0.0, 0.0, 0.0001));
			vec2 xy = r.xy * 2.0 - 1.0;
			n = n * sqrt(max(1.0 - dot(xy, xy), 0.05)) + lungo * xy.x + cross(n, lungo) * xy.y;
			p.a = max(dot(n, SOLE), 0.0) * r.a / max(tinta.a, 0.01);
#endif
		}
		esce = c * (l.rgb + COLORE_SOLE * (forza_sole * tinta.a * l.a * p.a));
	} else {
		vec3 c = tinta.rgb;
		vec3 n = normalize(forma);
		if (codice < 0.5 || codice > 5.5) {
			c *= p.rgb * p.rgb * (1.0 - vec3(0.48, 0.51, 0.60) * smoothstep(0.30, 0.95, posto.a));
		} else {
			p.a = 0.5;
		}
		c = smorza(c);
		float faccia = dot(n, SOLE);
		float s = 0.0;
		if (faccia > 0.0) {
			s = sole_svelto(mondo, n, distance(CAMERA_POSITION_WORLD, mondo)) * vivo(mondo, velo.zw);
		}
		esce = c * (posto.rgb + COLORE_SOLE * (forza_sole * s * max(faccia, 0.0) * 2.0 * p.a));
		if (codice > 5.5) {
			vec3 verso = normalize(CAMERA_POSITION_WORLD - mondo);
			float lucido = max(dot(n, normalize(SOLE + verso)), 0.0);
			lucido *= lucido;
			lucido *= lucido;
			lucido *= lucido;
			esce += c * COLORE_SOLE * (s * lucido * lucido * 2.2) + c * posto.rgb * max(reflect(-verso, n).y, 0.0) * 0.6;
		}
		if (codice > 1.5 && codice < 2.5) {
			esce = tinta.rgb * 1.5;
		}
	}
	ALBEDO = COME_SI_VEDE(si_vede(esce, velo.xy));
}
