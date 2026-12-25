shader_type canvas_item;
// Bomen en struiken bewegen zacht mee met de wind. Alleen het beeld schuift; de
// voet van de stam staat stil. Vlagen trekken als een golf over de kaart.

uniform float strength = 3.0;
// Hoogte in de afbeelding (0 is boven) waar de stam de grond raakt.
uniform float foot = 0.75;

varying flat vec2 origin;
// Doorzichtigheid en kleur van de sprite, zonder de texture.
varying vec4 tint;

void vertex() {
	origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	tint = COLOR;
}

void fragment() {
	float high = clamp((foot - UV.y) / foot, 0.0, 1.0);
	float phase = origin.x * 0.0052 + origin.y * 0.0031;
	float gust = 0.55 + 0.45 * sin(TIME * 0.37 - phase * 0.6);
	float sway = sin(TIME * 1.25 - phase) + 0.45 * sin(TIME * 2.9 + origin.x * 0.05);
	vec2 at = UV;
	at.x += sway * gust * strength * high * high * TEXTURE_PIXEL_SIZE.x;
	// Losse takken trillen elk op hun eigen maat.
	at += sin(TIME * 3.4 + UV.yx * 37.0 + origin.x) * high * gust * strength * 0.22 * TEXTURE_PIXEL_SIZE;
	COLOR = tint * texture(TEXTURE, at);
}
