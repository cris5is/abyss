shader_type canvas_item;

// Numărul de trepte/nivele de culoare
uniform int levels : hint_range(1,32)=4;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;

void fragment() {
    // Citește culoarea de pe ecran
    vec4 color = texture(SCREEN_TEXTURE, SCREEN_UV);
    
    // Posterizează fiecare componentă RGB
    color.rgb = floor(color.rgb * float(levels)) / float(levels);
    
    COLOR = color;
}
