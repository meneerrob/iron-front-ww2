shader_type canvas_item;
// Eén strook lage mist op één diepte. Samen hangen de stroken tussen de bomen.
// UV is de plek in de wereld, COLOR.r de hoogte in de strook en COLOR.g de rand.

const int MAX_LIGHTS = 8;
const float BELOW = 26.0;
const float ABOVE = 88.0;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 mist_color : source_color = vec3(0.8, 0.86, 0.82);
uniform float density = 0.4;
// Per lichtflits: plek, straal en sterkte.
uniform vec4 lights[MAX_LIGHTS];
uniform int light_count = 0;

float soft(vec2 uv) {
	// Een kleiner beeldniveau geeft zachte flarden zonder korrel.
	return (textureLod(noise, uv, 2.2).r - 0.5) * 6.0;
}

void fragment() {
	float height = mix(-BELOW, ABOVE, COLOR.r);
	// De grond ligt schuin, dus schermhoogte telt daar dubbel.
	vec2 ground = vec2(UV.x, (UV.y + height * 1.35) * 2.0);
	vec2 wind = vec2(TIME * 0.0032, TIME * 0.0014);
	float bank = soft(ground / 3400.0 - wind * 1.8) * 0.42 + soft(ground / 1300.0 + 0.3 - wind * 3.1) * 0.3;
	float thick = pow(clamp(0.5 + bank, 0.0, 1.0), 1.35);
	float profile = clamp((height + BELOW) / 34.0, 0.0, 1.0) * pow(clamp((ABOVE - height) / 76.0, 0.0, 1.0), 1.2);
	float glow = 0.0;
	for (int i = 0; i < light_count; i++) {
		vec2 away = (UV - lights[i].xy) / (lights[i].z * vec2(1.0, 0.7));
		glow += lights[i].w * exp(-dot(away, away));
	}
	glow = min(glow, 1.2);
	vec3 lit = clamp(mist_color + glow * vec3(0.35, -0.02, -0.36), 0.0, 1.0);
	COLOR = vec4(lit, clamp(profile * thick * density * COLOR.g * (1.0 + glow * 0.2), 0.0, 1.0));
}
