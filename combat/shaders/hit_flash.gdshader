shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	ALBEDO = flash_color.rgb;
	ALPHA = clamp(flash_color.a * intensity, 0.0, 1.0);
}
