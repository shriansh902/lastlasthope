shader_type canvas_item;

// Uniforms allow you to edit these values in the Inspector without changing code
uniform vec4 water_color : source_color = vec4(0.0, 0.5, 1.0, 0.6);
uniform vec4 glow_color : source_color = vec4(0.5, 0.9, 1.0, 1.0);
uniform float speed = 3.0;
uniform float frequency = 0.05;
uniform float amplitude = 10.0;
uniform float glow_thickness = 0.05; // How thick the glowing top line is

void vertex() {
	// Only move the top vertices (where VERTEX.y is 0)
	// This prevents the bottom of the water from waving
	if (VERTEX.y <= 0.0) {
		float wave = sin(TIME * speed + VERTEX.x * frequency) * amplitude;
		VERTEX.y += wave;
	}
}

void fragment() {
	// Base color of the water
	vec4 color = water_color;

	// Create a glowing "line" at the very top edge
	if (UV.y < glow_thickness) {
		color = glow_color;
	}

	COLOR = color;
}