shader_type canvas_item;
// Weichgezeichneter, leicht getönter Hintergrund hinter Menüs.

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float blur_level : hint_range(0.0, 5.0) = 2.6;
uniform vec4 tint : source_color = vec4(0.07, 0.2, 0.23, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.5;

void fragment() {
	// Neun Abtastungen glätten die groben Stufen der kleinen Mipmaps.
	vec2 spread = SCREEN_PIXEL_SIZE * exp2(blur_level);
	vec3 color = vec3(0.0);
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			color += textureLod(screen_texture, SCREEN_UV + vec2(float(x), float(y)) * spread, blur_level).rgb;
		}
	}
	COLOR = vec4(mix(color / 9.0, tint.rgb, tint_amount), 1.0);
}
