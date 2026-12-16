shader_type canvas_item;
// Niebla de guerra pintada en el terreno (#210, ver `FogLayer`). Cada píxel del suelo busca la visión de SU casilla: pasa su
// posición al llano (sumando lo que sube su capa) y lee `mask` (un píxel por casilla: R = conocida, G = visible ahora).
// El filtrado lineal de `mask` da el borde suave, sin rejilla. Lo nunca visto es opaco hasta el mismo límite de la casilla:
// el degradado cae siempre del lado de lo conocido, así que no se cuela nada de lo que no se ha visto.
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 map_size = vec2(1.0);
// Píxeles que sube esta capa respecto al llano (`ReliefShape.lift`).
uniform float lift = 0.0;
uniform vec4 shroud_color : source_color;
uniform float explored_brightness = 0.55;
uniform float explored_desaturation = 0.45;
// Falso hasta que hay visión: sin niebla, el suelo se ve tal cual.
uniform bool enabled = false;
varying vec2 world_pos;

void vertex() {
	// Posición en el lienzo: el nodo de la vista está en el origen, así que coincide con la del mapa (más lo que sube la capa).
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// Casilla (con decimales) del punto `p` del llano: inversa de `TileMapLayer.map_to_local` para rombos de 64 × 32.
vec2 cell_of(vec2 p) {
	float u = (p.x - 32.0) / 32.0;
	float v = (p.y - 16.0) / 16.0;
	return vec2((u + v) * 0.5, (v - u) * 0.5);
}

void fragment() {
	vec4 col = COLOR; // en Godot 4, COLOR ya trae la textura por el modulate
	if (enabled) {
		vec2 c = cell_of(floor(world_pos) + 0.5 + vec2(0.0, lift));
		vec2 m = texture(mask, (c + 0.5) / map_size).rg;
		if (c.x < -0.5 || c.y < -0.5 || c.x > map_size.x - 0.5 || c.y > map_size.y - 0.5) {
			m = vec2(0.0);
		}
		float shroud = 1.0 - smoothstep(0.5, 0.95, m.r);
		float dim = 1.0 - m.g;
		float grey = dot(col.rgb, vec3(0.299, 0.587, 0.114));
		vec3 rgb = mix(col.rgb, vec3(grey) * vec3(0.95, 0.97, 1.05), dim * explored_desaturation);
		rgb *= mix(1.0, explored_brightness, dim);
		col.rgb = mix(rgb, shroud_color.rgb, shroud);
	}
	COLOR = col;
}
