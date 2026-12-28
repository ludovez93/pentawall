shader_type spatial;
// Pietra, legno, ferro e terra del castello (tappa 23): `castello.gdshaderinc` dice come arriva la luce.
// L'alfa del colore è strato × 8 + codice: 0 materia, 1 tinta unita, 2 acceso, 5 cosa sparsa (la luce sta nell'istanza), 6 metallo, 7 terreno.
render_mode unshaded, shadows_disabled, fog_disabled;

#include "res://assets/castello/castello.gdshaderinc"

#ifdef SENZA_ANISO
uniform sampler2DArray colori : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray rilievi : filter_linear_mipmap, repeat_enable;
#else
uniform sampler2DArray colori : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray rilievi : filter_linear_mipmap_anisotropic, repeat_enable;
#endif
uniform sampler2D macchie : filter_linear_mipmap, repeat_enable;
uniform float rilievo = 1.0;
uniform vec4 tutti_i_piedi; // la palla che li tiene dentro tutti, col raggio al quadrato: fuori non si contano
uniform vec4 piedi[8]; // dove qualcosa tocca terra: punto e raggio (`AltoLivello._segna_i_piedi`)
varying vec3 mondo;
varying vec3 forma; // la normale della forma, nel mondo
varying vec4 lungo; // la tangente, e il verso dell'altra
varying vec3 tinta;
varying vec4 cielo; // la luce cotta, e lo sporco
varying flat vec2 cosa; // strato, codice

void vertex() {
	float numero = floor(COLOR.a * 255.0 + 0.5);
	float strato = floor(numero / 8.0);
	float codice = numero - strato * 8.0;
	cosa = vec2(strato, codice);
	if (codice > 4.5 && codice < 5.5) {
		// Un ciottolo: fra tre e sette metri scivola nella forma semplice, che da lì in poi prende il suo posto (`prato.gd`).
		float k = smoothstep(3.0, 7.0, distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz));
		VERTEX += CUSTOM0.xyz * k;
		NORMAL += CUSTOM1.xyz * k;
		UV += UV2 * k;
	}
	mondo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	forma = normalize(mat3(MODEL_MATRIX) * NORMAL);
	lungo = vec4(normalize(mat3(MODEL_MATRIX) * TANGENT), 1.0);
	lungo.w = dot(cross(NORMAL, TANGENT), BINORMAL) < 0.0 ? -1.0 : 1.0;
	tinta = codice > 6.5 ? COLOR.rgb : COLOR.rgb * COLOR.rgb * 1.5625;
	cielo = codice > 4.5 && codice < 5.5 ? INSTANCE_CUSTOM : cotto(CUSTOM0.xy);
	cielo.rgb = all_ombra(cielo.rgb * cielo.rgb * LUCE_MASSIMA);
}

vec3 sporca(vec3 c, float sporco, vec4 m, float fuga, float su) {
#ifdef SENZA_SPORCO
	return c;
#endif
	float quanto = smoothstep(0.30, 0.95, sporco + (m.g - 0.5) * 0.9 + (1.0 - fuga) * 0.35);
	vec3 di = mix(vec3(0.30, 0.25, 0.19), vec3(0.30, 0.34, 0.15), clamp(su * 1.2 + (m.b - 0.5) * 2.0, 0.0, 1.0));
	return mix(c, c * di * 1.35, quanto * 0.85);
}

// Sotto una suola il cielo non si vede: scuro stretto attorno al piede, che si perde in due palmi.
float appoggio(vec3 p) {
	float resta = 1.0;
#ifdef LEGGERA
	vec3 da = p - tutti_i_piedi.xyz;
	if (dot(da, da) > tutti_i_piedi.w) {
		return 1.0;
	}
#endif
	for (int i = 0; i < 8; i++) {
		vec3 d = p - piedi[i].xyz;
		float q = 1.0 + (dot(d.xz, d.xz) + 4.0 * d.y * d.y) / (piedi[i].w * piedi[i].w + 0.0001);
		resta *= 1.0 - 0.78 * step(0.01, piedi[i].w) / (q * q);
	}
	return resta;
}

void fragment() {
	vec3 verso = CAMERA_POSITION_WORLD - mondo;
	float lontano = length(verso);
	verso /= lontano;
	vec3 n = normalize(forma);
	vec3 g = n;
	vec3 c;
	float ruvido = 0.85;
	float chiuso = 1.0;
	float metallo = 0.0;
	float bagnato = 0.0;
	float acceso = 0.0;
	vec4 m = texture(macchie, vec2(mondo.x + mondo.y * 0.37, mondo.z - mondo.y * 0.71) * 0.11);
#ifdef SENZA_TERRENO
	if (cosa.y > 6.5) {
		c = vec3(0.12, 0.10, 0.06);
	} else
#endif
	if (cosa.y > 6.5) {
		// Per terra: prato, erba secca, terra battuta e ghiaia. Vince la materia che lì è più alta, non una sfumatura.
		vec2 u = mondo.xz;
		// Fuori dalle mura si guarda lontano: le macchie, che si ripetono ogni nove metri, venivano in fila come una scacchiera. Là le fanno due giri larghi, storti fra loro.
		float fuori = smoothstep(4.0, 16.0, max(abs(u.x) - 47.0, abs(u.y - 3.0) - 37.0));
		if (fuori > 0.0) {
			vec4 larghe = texture(macchie, u * mat2(vec2(0.0094, 0.0041), vec2(-0.0041, 0.0094)));
			vec4 mezze = texture(macchie, u.yx * vec2(0.0270, 0.0231) + 0.37);
			m = mix(m, clamp((larghe * 0.65 + mezze * 0.35 - 0.5) * 1.25 + 0.5, 0.0, 1.0), fuori);
		}
		vec4 r;
		float secca = smoothstep(0.35, 0.65, m.r);
		float terra = clamp(tinta.r + (m.b - 0.5) * 0.35, 0.0, 1.0);
		float sassi = clamp(tinta.g + (m.g - 0.5) * 0.5, 0.0, 1.0);
#ifdef LEGGERA
		// Si leggono solo le materie che qui hanno un peso (passo E6): il risultato è lo stesso. I margini tengono conto del punto accanto (`fwidth`).
		vec2 dux = dFdx(u);
		vec2 duy = dFdy(u);
		float tt = terra * 2.0 - 1.0;
		bool serve_prato = tt < 0.70;
		bool serve_terra = tt > -0.70;
		vec4 rp = vec4(0.5, 0.5, 0.8, 0.45);
		vec3 cp = vec3(0.0);
		vec4 rt = rp;
		vec3 ct = vec3(0.0);
		if (serve_prato) {
			if (secca > 0.0) {
				rp = textureGrad(rilievi, vec3(u * 0.62, 7.0), dux * 0.62, duy * 0.62);
				cp = textureGrad(colori, vec3(u * 0.62, 7.0), dux * 0.62, duy * 0.62).rgb;
			}
			if (secca < 1.0) {
				vec4 rv = textureGrad(rilievi, vec3(u.yx * 0.55, 6.0), dux.yx * 0.55, duy.yx * 0.55);
				vec3 cv = textureGrad(colori, vec3(u.yx * 0.55, 6.0), dux.yx * 0.55, duy.yx * 0.55).rgb;
				rp = mix(rp, rv, 1.0 - secca);
				cp = mix(cp, cv, 1.0 - secca);
			}
		}
		if (serve_terra) {
			float s = sassi * 1.5 - 0.75;
			if (s < 0.73) {
				rt = textureGrad(rilievi, vec3(u * 0.53, 4.0), dux * 0.53, duy * 0.53);
				ct = textureGrad(colori, vec3(u * 0.53, 4.0), dux * 0.53, duy * 0.53).rgb;
			}
			if (s > -0.73) {
				vec4 rg = textureGrad(rilievi, vec3(u.yx * 0.71, 5.0), dux.yx * 0.71, duy.yx * 0.71);
				vec3 cg = textureGrad(colori, vec3(u.yx * 0.71, 5.0), dux.yx * 0.71, duy.yx * 0.71).rgb;
				float kg = s < 0.73 ? smoothstep(-0.12, 0.12, s + (rg.a - rt.a) * 0.6) : 1.0;
				rt = mix(rt, rg, kg);
				ct = mix(ct, cg, kg);
			}
		}
		float kt = !serve_terra ? 0.0 : (!serve_prato ? 1.0 : smoothstep(-0.14, 0.14, tt + (rt.a - rp.a) * 0.55));
#else
		vec4 rp = texture(rilievi, vec3(u * 0.62, 7.0));
		vec3 cp = texture(colori, vec3(u * 0.62, 7.0)).rgb;
#ifdef QUATTRO_TERRE
		rp = mix(rp, texture(rilievi, vec3(u.yx * 0.55, 6.0)), 1.0 - secca);
		cp = mix(cp, texture(colori, vec3(u.yx * 0.55, 6.0)).rgb, 1.0 - secca);
#else
		cp *= mix(vec3(0.72, 0.86, 0.60), vec3(1.0), secca);
#endif
		vec4 rt = texture(rilievi, vec3(u * 0.53, 4.0));
		vec3 ct = texture(colori, vec3(u * 0.53, 4.0)).rgb;
#ifdef QUATTRO_TERRE
		vec4 rg = texture(rilievi, vec3(u.yx * 0.71, 5.0));
		vec3 cg = texture(colori, vec3(u.yx * 0.71, 5.0)).rgb;
		float kg = smoothstep(-0.12, 0.12, sassi * 1.5 - 0.75 + (rg.a - rt.a) * 0.6);
		rt = mix(rt, rg, kg);
		ct = mix(ct, cg, kg);
#endif
		float kt = smoothstep(-0.14, 0.14, terra * 2.0 - 1.0 + (rt.a - rp.a) * 0.55);
#endif
		r = mix(rp, rt, kt);
		c = mix(cp, ct, kt);
		c *= c;
		vec2 xy = (r.xy * 2.0 - 1.0) * rilievo * 1.15;
#ifdef SENZA_RILIEVO
		xy = vec2(0.0);
#endif
		n = normalize(vec3(n.x + xy.x, n.y, n.z - xy.y));
		bagnato = smoothstep(0.35, 0.75, tinta.b + (0.5 - r.a) * 0.5);
		ruvido = mix(r.z, 0.12, bagnato);
		c *= (1.0 - 0.55 * bagnato) * (0.46 + 0.74 * m.r) * mix(vec3(0.86, 0.96, 0.80), vec3(0.92, 0.84, 0.76), kt);
		n = normalize(mix(n, g, bagnato * 0.8));
		chiuso = 0.55 + 0.45 * r.a;
	} else if (cosa.y > 0.5 && cosa.y < 2.5) {
		c = tinta;
		acceso = step(1.5, cosa.y);
	} else {
		vec3 dove = vec3(UV, cosa.x);
		vec4 r = texture(rilievi, dove);
		c = texture(colori, dove).rgb;
		c *= c;
		vec2 xy = (r.xy * 2.0 - 1.0) * rilievo;
#ifdef GRANA
		// Da vicino un secondo rilievo, lo stesso tre volte e mezza più fitto: la grana che la fotografia non ha.
		if (lontano < 9.0) {
			vec4 fine = texture(rilievi, vec3(UV.yx * 3.6 + 0.37, cosa.x));
			float k = 1.0 - smoothstep(4.0, 9.0, lontano);
			xy += (fine.xy * 2.0 - 1.0) * 0.55 * k;
			c *= 1.0 + (fine.w - 0.85) * 0.5 * k;
		}
#endif
		vec3 t = normalize(lungo.xyz - n * dot(n, lungo.xyz));
#ifdef SENZA_RILIEVO
		xy = vec2(0.0);
		r.a = 1.0;
#endif
		n = normalize(n * sqrt(max(1.0 - dot(xy, xy), 0.1)) + t * xy.x + cross(n, t) * lungo.w * xy.y);
		ruvido = r.z;
		chiuso = r.a;
		metallo = cosa.y > 5.5 ? 1.0 : 0.0;
		c *= tinta * (0.80 + 0.40 * m.r);
		if (metallo < 0.5) {
			c = sporca(c, cielo.a, m, chiuso, g.y);
		} else {
			ruvido = mix(ruvido, 0.35, 0.5);
		}
	}
	if (acceso < 0.5) {
		c = smorza(c);
	}
	float di_faccia = max(dot(n, SOLE), 0.0);
	float sole = 0.0;
	if (di_faccia > 0.0) {
		sole = sole_in(mondo, g, lontano) * vivo_in(mondo);
	}
#ifndef SENZA_APPOGGIO
	if (lontano < 18.0 && g.y > 0.5) {
		float a = appoggio(mondo);
		chiuso *= a;
		sole *= 0.35 + 0.65 * a;
	}
#endif
	// Il cielo sta in alto: una faccia del rilievo girata in su ne prende di più, una girata in giù quasi niente.
	// Un minimo di cielo arriva dappertutto: nemmeno in fondo a una fessura è nero.
	vec3 dal_cielo = (max(cielo.rgb, vec3(0.150, 0.158, 0.175)) + 0.012) * (0.15 + 0.85 * chiuso) * mix(1.0, (n.y * 0.5 + 0.55) / (g.y * 0.5 + 0.55), 0.85);
	vec3 dal_sole = COLORE_SOLE * forza_sole * sole * di_faccia;
	vec3 lucido = mix(vec3(0.035), c, metallo);
	vec3 esce = c * (1.0 - metallo) * (dal_sole + dal_cielo);
#ifdef LUCIDO
	vec3 mezzo = normalize(SOLE + verso);
	float a2 = ruvido * ruvido * ruvido * ruvido + 0.002;
	float d = dot(n, mezzo) * dot(n, mezzo) * (a2 - 1.0) + 1.0;
	float taglio = pow(1.0 - max(dot(n, verso), 0.0), 5.0);
	esce += dal_sole * (lucido + (1.0 - lucido) * taglio * 0.4) * a2 / (d * d) * 0.25;
	vec3 spec = reflect(-verso, n);
	esce += dal_cielo * (lucido + (vec3(1.0 - ruvido) - lucido * 0.5) * taglio) * mix(vec3(0.45, 0.42, 0.38), vec3(1.5, 1.7, 2.0), smoothstep(-0.15, 0.45, spec.y)) * (1.0 - ruvido * 0.6);
#else
	esce += c * metallo * (dal_sole + dal_cielo) * 0.8;
#endif
	esce = mix(esce, tinta * 1.5, acceso);
#ifdef SENZA_LUCE
	esce = c;
#endif
	ALBEDO = COME_SI_VEDE(pellicola(aria(esce, lontano, -verso)));
}
