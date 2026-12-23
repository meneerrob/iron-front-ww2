shader_type canvas_item;
// Twee banden met een licht profiel, die langzaam verdwijnen.

uniform float now = 0.0;
uniform float lifetime = 14.0;

varying float age;

void vertex() {
	age = (now - INSTANCE_CUSTOM.x) / lifetime;
}

void fragment() {
	float side = abs(UV.y - 0.5);
	float band = smoothstep(0.25, 0.29, side) * (1.0 - smoothstep(0.45, 0.49, side));
	float tread = 0.72 + 0.28 * step(0.5, fract(UV.x * 4.0));
	float fade = clamp((1.0 - age) * 1.6, 0.0, 1.0);
	COLOR = vec4(0.16, 0.12, 0.07, band * tread * fade * 0.34);
}
