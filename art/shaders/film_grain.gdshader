shader_type canvas_item;

uniform float grain_amount : hint_range(0.0, 1.0) = 0.15;
uniform float speed : hint_range(0.0, 20.0) = 8.0;

// Pseudo-random generator function
float random(vec2 uv) {
	return fract(sin(dot(uv.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	
	// Generate animated noise based on UV coordinates and TIME
	vec2 slowed_uv = UV * vec2(float(textureSize(TEXTURE, 0).x), float(textureSize(TEXTURE, 0).y));
	float noise = random(floor(slowed_uv + vec2(TIME * speed)));
	
	// Apply grain intensity around the neutral center (0.5)
	color.rgb += (noise - 0.5) * grain_amount;
	
	COLOR = color;
}