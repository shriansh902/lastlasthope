shader_type canvas_item;

uniform float blur_size : hint_range(0.0, 10.0) = 2.0;
uniform float pixel_size = 96.0; // Your sprite resolution

void fragment() {
    // Snap the UV to the pixel grid so the blur stays blocky
    vec2 grid_uv = floor(UV * pixel_size) / pixel_size;
    
    vec4 color = vec4(0.0);
    float total_weight = 0.0;
    
    // Sample surrounding pixels on the grid
    for(float x = -1.0; x <= 1.0; x++) {
        for(float y = -1.0; y <= 1.0; y++) {
            vec2 offset = vec2(x, y) * (blur_size / pixel_size);
            color += texture(TEXTURE, grid_uv + offset);
            total_weight += 1.0;
        }
    }
    
    COLOR = color / total_weight;
vec4 tex_color = texture(TEXTURE, UV);
    
    // Check if the pixel is "Bright" (like your gems)
    // Adjust the 0.8 to control what starts glowing
    float brightness = (tex_color.r + tex_color.g + tex_color.b) / 3.0;
    
    if (brightness > 0.7) {
        // Apply blur only to bright parts
        // (Insert blur logic here)
        COLOR = tex_color * 1.5; // Make it pop
    } else {
        COLOR = tex_color; // Keep the stone body sharp
    }
}
