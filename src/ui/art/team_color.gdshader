shader_type canvas_item;
// Color de equipo: mezcla `team_color` sobre la hoja donde la máscara es opaca.
// Solo usa funciones del renderer de compatibilidad (válido para la exportación web).

uniform sampler2D team_mask : filter_nearest;
uniform vec4 team_color : source_color = vec4(1.0, 0.0, 0.0, 1.0);

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float m = texture(team_mask, UV).a;
	COLOR = vec4(mix(base.rgb, base.rgb * team_color.rgb * 1.6, m), base.a);
}
