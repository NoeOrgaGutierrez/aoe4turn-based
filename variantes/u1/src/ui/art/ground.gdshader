shader_type canvas_item;
// Suelo del mapa (docs/diseño/arte.md): mezcla los suelos de las casillas vecinas para que no se note la cuadrícula, dibuja
// orillas, agua y vados, y encima la niebla. `casillas` tiene un píxel por casilla: R = suelo (255 = sin explorar),
// G = profundidad del agua, B = visión (0 nunca vista, 0,5 explorada, 1 visible). El suelo se lee casilla a casilla
// (`texelFetch`) y la visión, ya fundida entre vecinas.
uniform sampler2DArray suelos : filter_linear_mipmap, repeat_enable;
uniform sampler2D casillas : filter_linear, repeat_disable;
uniform sampler2D azar : filter_linear, repeat_enable; // `GroundLayer.noise`
uniform vec2 tam;      // casillas del mapa
uniform vec2 origen;   // centro de la casilla (0, 0) en el mundo
uniform vec2 baldosa = vec2(512.0, 256.0);

const int ARENA = 2;
const int LECHO = 6;
const int AGUA = 7;

varying vec2 mundo;

void vertex() {
	mundo = VERTEX;
}

// Ruido suave: cuatro distintos (uno por canal) en una lectura. Calcularlo aquí es lo que más costaba a una gráfica modesta.
vec4 ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	return textureLod(azar, (i + f * f * (3.0 - 2.0 * f) + 0.5) / 256.0, 0.0);
}

// Dos trozos distintos de la misma baldosa, mezclados a manchas: así no se ve la repetición.
vec3 suelo(int k, vec2 uv, float mancha, float lod) {
	vec3 a = mancha < 1.0 ? textureLod(suelos, vec3(uv, float(k)), lod).rgb : vec3(0.0);
	vec3 b = mancha > 0.0 ? textureLod(suelos, vec3(uv + vec2(0.37, 0.61), float(k)), lod).rgb : vec3(0.0);
	return mix(a, b, mancha);
}

void fragment() {
	vec2 rel = mundo - origen;
	vec2 g = vec2(rel.x / 64.0 + rel.y / 32.0, rel.y / 32.0 - rel.x / 64.0) + 100.0;
	vec2 uv = mundo / baldosa;
	float lod = log2(max(length(dFdx(mundo)), length(dFdy(mundo)))); // la baldosa tiene un píxel por unidad del mundo
	float mancha = smoothstep(0.40, 0.60, ruido(g * 0.31 + 7.0).r);

	// Las fronteras serpentean, pero el centro de cada casilla es siempre de su terreno.
	vec2 q = g + (ruido(g * 1.6).rg - 0.5) * 0.55 + (ruido(g * 6.0).rb - 0.5) * 0.20;
	vec2 base = floor(q);
	vec2 f = smoothstep(0.12, 0.88, q - base);
	base -= 100.0;

	float total = 0.0;
	float agua = 0.0;
	float vado = 0.0;
	float hondo = 0.0;
	float pesos = 0.0;
	vec3 tierra = vec3(0.0);
	int ultimo = -1; // casi siempre las cuatro casillas son del mismo suelo: se lee una vez
	vec3 pintura = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 e = vec2(float(i & 1), float(i >> 1));
		vec2 c = base + e;
		float p = mix(1.0 - f.x, f.x, e.x) * mix(1.0 - f.y, f.y, e.y);
		if (p <= 0.0 || c.x < 0.0 || c.y < 0.0 || c.x >= tam.x || c.y >= tam.y) {
			continue;
		}
		vec4 m = texelFetch(casillas, ivec2(c), 0);
		int k = int(m.r * 255.0 + 0.5);
		if (k == 255) {
			continue; // lo no explorado ni se pinta ni se insinúa
		}
		total += p;
		if (k == AGUA) {
			agua += p;
			hondo += p * m.g;
		} else if (k == LECHO) {
			vado += p;
		} else {
			float w = p * p * p;
			if (k != ultimo) {
				pintura = suelo(k, uv, mancha, lod);
				ultimo = k;
			}
			tierra += w * pintura;
			pesos += w;
		}
	}
	if (total <= 0.0) {
		COLOR = vec4(0.0);
	} else {
		// La niebla lleva su propio borde, más tranquilo que el de los terrenos. Fuera del mapa no hay luz.
		vec2 qn = g + (ruido(g * 1.1 + 9.0).ra - 0.5) * 0.5;
		vec2 c = floor(qn) + smoothstep(0.0, 1.0, fract(qn)) - 100.0;
		vec2 dentro = clamp(c + 1.0, 0.0, 1.0) * clamp(tam - c, 0.0, 1.0);
		float luz = textureLod(casillas, (c + 0.5) / tam, 0.0).b * dentro.x * dentro.y;
		luz = smoothstep(0.0, 1.0, luz * 1.02) * 0.5 + luz * 0.5;

		float mojado = (agua + vado) / total;
		vec3 arena = mojado > 0.0 || pesos <= 0.0 ? suelo(ARENA, uv, mancha, lod) : vec3(0.0);
		vec3 color = pesos > 0.0 ? tierra / pesos : arena;
		color *= mix(0.88, 1.10, ruido(g * 0.17 + 3.0).r);
		if (mojado > 0.0) {
			vec3 playa = mix(arena, suelo(LECHO, uv, mancha, lod) * 1.15, 0.6);
			color = mix(color, playa * mix(1.0, 0.70, smoothstep(0.34, 0.50, mojado)), smoothstep(0.20, 0.38, mojado));
		}
		if (mojado > 0.5) {
			float cruce = vado / (agua + vado);
			float orilla = (mojado - 0.5) * 2.0;
			float d = (orilla * 0.42 + hondo / total * 0.75) * (1.0 - 0.80 * cruce);
			vec3 fondo = mix(arena * 0.80, suelo(LECHO, uv, mancha, lod), smoothstep(0.1, 0.6, cruce));
			float t = TIME * 0.010;
			float ola = textureLod(suelos, vec3(uv + vec2(t, t * 0.6), float(AGUA)), lod).g
				+ textureLod(suelos, vec3(uv * vec2(1.0, 1.0) + vec2(0.43 - t * 0.7, 0.21 + t), float(AGUA)), lod).g;
			ola = ola / 1.44;
			vec3 honda = mix(vec3(0.20, 0.45, 0.50), vec3(0.055, 0.20, 0.33), smoothstep(0.25, 0.95, d));
			color = mix(fondo * vec3(0.66, 0.88, 0.88), honda, smoothstep(0.02, 0.50, d));
			color *= clamp(1.0 + (ola - 1.0) * 2.6, 0.55, 1.6);
			color += vec3(0.45, 0.5, 0.5) * smoothstep(1.10, 1.20, ola);
			float espuma = 0.10 + 0.05 * sin(TIME * 0.8 + ruido(g * 1.3).r * 9.0);
			color = mix(color, vec3(0.86, 0.93, 0.92), (1.0 - smoothstep(espuma * 0.5, espuma, orilla)) * (1.0 - cruce) * (0.45 + 0.5 * ruido(g * 9.0).r));
		}
		COLOR = vec4(color * luz, 1.0);
	}
}
