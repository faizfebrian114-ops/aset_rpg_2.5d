shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;

uniform vec4 core_color : source_color = vec4(0.96, 0.99, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.28, 0.80, 1.0, 1.0);
uniform float sweep_progress : hint_range(0.0, 1.2) = 1.0;
uniform float dissolve_progress : hint_range(0.0, 1.0) = 0.0;
uniform float noise_scale : hint_range(2.0, 40.0) = 14.0;
uniform float glow_boost : hint_range(0.5, 6.0) = 2.4;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.55;
	v += amp * value_noise(p);
	p *= 2.07;
	amp *= 0.5;
	v += amp * value_noise(p);
	return v;
}

void fragment() {
	// UV.x = 0..1 along arc sweep, UV.y = 0..1 from inner radius to outer blade edge
	float arc_u = UV.x;
	float rad_v = UV.y;

	// Sweep head reveal along UV.x
	float sweep_mask = 1.0 - smoothstep(sweep_progress - 0.14, sweep_progress + 0.02, arc_u);

	// Taper crescent tips smoothly at start and end of arc
	float crescent_tips = sin(clamp(arc_u, 0.0, 1.0) * 3.14159265);
	crescent_tips = pow(max(crescent_tips, 0.0), 0.55);

	// Radial profile: soft inner fade, bright razor outer rim
	float inner_fade = smoothstep(0.0, 0.38, rad_v);
	float outer_rim = smoothstep(0.99, 0.84, rad_v);
	float blade_core = smoothstep(0.52, 0.90, rad_v);

	// Directional energy streak + dissolve noise stretched along the arc
	vec2 streak_uv = vec2(arc_u * noise_scale * 0.55 - sweep_progress * 1.8, rad_v * noise_scale * 1.6);
	float n = fbm(streak_uv);

	// Dissolve erodes from trailing tail & inner wake first
	float dissolve_field = n * 0.65 + rad_v * 0.25 + arc_u * 0.20;
	float threshold = dissolve_progress * 1.18;
	float dissolve_mask = smoothstep(threshold - 0.06, threshold + 0.08, dissolve_field);

	// Hot glowing rim right along the dissolve erosion boundary
	float dissolve_burn = smoothstep(threshold + 0.14, threshold, dissolve_field) * dissolve_mask;

	vec3 col = mix(edge_color.rgb, core_color.rgb, clamp(blade_core + dissolve_burn * 0.7, 0.0, 1.0));
	float alpha = sweep_mask * crescent_tips * inner_fade * outer_rim * dissolve_mask;

	ALBEDO = col * glow_boost;
	ALPHA = clamp(alpha * (0.45 + 0.55 * blade_core), 0.0, 1.0);
}
