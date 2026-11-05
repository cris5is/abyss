shader_type canvas_item;

uniform float grain_amount : hint_range(0.0, 1.0) = 0.15;
uniform float speed : hint_range(0.0, 20.0) = 8.0;

uniform float warp_intensity : hint_range(0.0, 0.1) = 0.005;
uniform float warp_speed : hint_range(0.0, 10.0) = 3.0;

float random(vec2 uv) {
    return fract(sin(dot(uv.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

void fragment() {
    vec2 uv = UV;

    uv.x += sin(uv.y * 15.0 + TIME * warp_speed) * warp_intensity;
    uv.y += cos(uv.x * 15.0 + TIME * warp_speed) * warp_intensity;
    
    vec4 color = texture(TEXTURE, uv);

    vec2 slowed_uv = uv * vec2(float(textureSize(TEXTURE, 0).x), float(textureSize(TEXTURE, 0).y));
    float noise = random(floor(slowed_uv + vec2(TIME * speed)));

    color.rgb += (noise - 0.5) * grain_amount;
    
    COLOR = color;
}