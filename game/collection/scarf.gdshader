shader_type canvas_item;

// Only fabric vertices use the half-alpha tag. Leave the cat, stitching
// and buttons untouched, even when they share this CanvasItem.
varying vec4 dye;
void vertex() {
	dye = COLOR;
	if (abs(dye.a - 0.5) < 0.01) {
		COLOR = vec4(1.0);
	}
}

void fragment() {
	if (abs(dye.a - 0.5) < 0.01) {
		vec3 yarn = COLOR.rgb;
		float light = dot(yarn, vec3(0.72, 0.18, 0.10));
		vec3 shade = dye.rgb * clamp(light / 0.60, 0.0, 1.0);
		float sheen = clamp((light - 0.60) * 1.7, 0.0, 0.65);
		COLOR.rgb = mix(shade, vec3(1.0), sheen);
	}
}
