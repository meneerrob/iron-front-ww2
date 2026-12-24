shader_type canvas_item;
// Roet en gaten op een beschadigd gebouw. De ruis ligt vast op de afbeelding.

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float damage : hint_range(0.0, 1.0) = 0.0;
uniform float shift = 0.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	float broad = (texture(noise, at / 1500.0 + shift).r - 0.5) * 6.0;
	float fine = (texture(noise, at / 900.0 + shift * 1.7).b - 0.5) * 6.0;
	float level = broad * 0.7 + fine * 0.45;
	// Roet kruipt over het gebouw naarmate het verder kapot is.
	float soot = smoothstep(1.5 - 2.4 * damage, 2.6 - 2.4 * damage, level + 0.9);
	vec3 color = base.rgb * mix(vec3(1.0), vec3(0.42, 0.38, 0.36), soot * min(1.0, damage * 1.6));
	// Gaten met een lichte breukrand, vooral in dak en bovenste verdieping.
	float edge = 2.5 - 1.55 * damage + UV.y * 0.7;
	float hole = smoothstep(edge, edge + 0.1, level);
	float rim = smoothstep(edge - 0.16, edge, level) * (1.0 - hole);
	color = mix(color, color * 1.25 + 0.05, rim * step(0.2, damage));
	color = mix(color, vec3(0.075, 0.062, 0.055) * (0.8 + fine * 0.12), hole * step(0.2, damage));
	COLOR = vec4(color, base.a) * tint;
}
