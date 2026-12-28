shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Stylized 3D RPG World-Space Village Hub Ground & Plaza Road Shader
// Derived from stylized_forest_ground.gdshader for seamless Golden Afternoon palette consistency,
// sculpting flat village roads, Guild Hall courtyard, Merchant market square, and East Forest Gate path.

group_uniforms grass_palette;
uniform vec4 grass_warm_moss : source_color = vec4(0.255, 0.450, 0.170, 1.0);
uniform vec4 grass_deep_shade : source_color = vec4(0.120, 0.265, 0.150, 1.0);
uniform vec4 grass_sunlit_patch : source_color = vec4(0.425, 0.555, 0.195, 1.0);
uniform vec4 grass_forest_edge : source_color = vec4(0.085, 0.190, 0.120, 1.0);

group_uniforms dirt_path_palette;
uniform vec4 dirt_edge_soil : source_color = vec4(0.335, 0.240, 0.160, 1.0);
uniform vec4 dirt_main_ochre : source_color = vec4(0.575, 0.435, 0.285, 1.0);
uniform vec4 dirt_worn_center : source_color = vec4(0.685, 0.555, 0.395, 1.0);
uniform vec4 dirt_pebble_tint : source_color = vec4(0.485, 0.455, 0.405, 1.0);

group_uniforms surface_detail;
uniform float macro_noise_scale : hint_range(0.02, 0.5) = 0.10;
uniform float detail_noise_scale : hint_range(0.15, 4.0) = 0.65;
uniform float micro_grain_scale : hint_range(0.5, 8.0) = 2.4;
uniform float normal_strength : hint_range(0.0, 1.0) = 0.18;
uniform float grass_roughness_base : hint_range(0.5, 1.0) = 0.90;
uniform float dirt_roughness_base : hint_range(0.5, 1.0) = 0.92;

varying vec3 v_world_pos;

vec2 grad2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	float ang = fract((p3.x + p3.y) * p3.z) * 6.28318530718;
	return vec2(cos(ang), sin(ang));
}

float simplex_noise(vec2 p) {
	const float K1 = 0.366025404;
	const float K2 = 0.211324865;

	vec2 i = floor(p + (p.x + p.y) * K1);
	vec2 a = p - i + (i.x + i.y) * K2;
	float m = step(a.y, a.x);
	vec2 o = vec2(m, 1.0 - m);
	vec2 b = a - o + K2;
	vec2 c = a - 1.0 + 2.0 * K2;

	vec3 h = max(0.5 - vec3(dot(a, a), dot(b, b), dot(c, c)), 0.0);
	vec3 h4 = h * h * h * h;
	vec3 n = h4 * vec3(
		dot(a, grad2(i)),
		dot(b, grad2(i + o)),
		dot(c, grad2(i + vec2(1.0, 1.0)))
	);
	return clamp(dot(n, vec3(70.0)) * 0.5 + 0.5, 0.0, 1.0);
}

float fbm3(vec2 p) {
	mat2 rot = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	float v = 0.57 * simplex_noise(p);
	p = rot * (p * 2.03) + vec2(17.3, 9.1);
	v += 0.29 * simplex_noise(p);
	p = rot * (p * 2.05) + vec2(5.7, 23.4);
	v += 0.14 * simplex_noise(p);
	return v;
}

float fbm2(vec2 p) {
	mat2 rot = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	float v = 0.66 * simplex_noise(p);
	p = rot * (p * 2.07) + vec2(13.1, -8.4);
	v += 0.34 * simplex_noise(p);
	return v;
}

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 0.0001), 0.0, 1.0);
	return length(pa - ba * h);
}

// Continuous SDF for the Settlement Plaza layout:
//  - Central circular/oval village gathering plaza around (-1.5, +0.8)
//  - North branch & apron to Guild Hall entrance (-2.95, -6.30)
//  - East-North branch to Merchant Market Kiosk (+7.2, -1.8) & NE Cottage (+11.6, -5.8)
//  - West branching lane to West Homestead (-15.0, -4.0) & SW Weaver's Cottage (-16.6, +1.5)
//  - East Forest Road running straight through the open East Border Gate (+20.4, +0.85) into the woods (+33.0)
float eval_path_sdf(vec2 p) {
	float d_plaza = length((p - vec2(-1.5, 0.8)) * vec2(0.80, 0.94)) - 4.95;

	float d_north_path = sd_segment(p, vec2(-1.8, 0.2), vec2(-3.0, -7.2)) - 2.15;
	float d_guild_apron = length((p - vec2(-2.6, -5.6)) * vec2(0.85, 1.10)) - 2.85;

	float d_east_north = sd_segment(p, vec2(1.4, 0.1), vec2(7.0, -1.9)) - 2.10;
	float d_market_plaza = length((p - vec2(7.2, -1.8)) * vec2(0.86, 1.05)) - 2.95;
	float d_ne_cottage = sd_segment(p, vec2(8.4, -2.4), vec2(11.6, -5.8)) - 1.20;

	float d_west_stem = sd_segment(p, vec2(-4.8, 0.7), vec2(-11.4, -0.6)) - 1.75;
	float d_west_homestead = sd_segment(p, vec2(-11.4, -0.6), vec2(-15.0, -4.0)) - 1.35;
	float d_sw_cottage = sd_segment(p, vec2(-11.4, -0.6), vec2(-16.6, 1.5)) - 1.35;

	float d_east_road_a = sd_segment(p, vec2(2.0, 0.85), vec2(12.0, 0.72)) - 1.95;
	float d_east_road_b = sd_segment(p, vec2(12.0, 0.72), vec2(33.0, 0.90)) - 1.90;

	float d = smin(d_plaza, d_north_path, 1.85);
	d = smin(d, d_guild_apron, 1.65);
	d = smin(d, d_east_north, 1.75);
	d = smin(d, d_market_plaza, 1.65);
	d = smin(d, d_ne_cottage, 1.45);
	d = smin(d, d_west_stem, 1.75);
	d = smin(d, d_west_homestead, 1.45);
	d = smin(d, d_sw_cottage, 1.45);
	d = smin(d, d_east_road_a, 1.95);
	d = smin(d, d_east_road_b, 1.55);
	return d;
}

float eval_soft_height(vec2 wp, float soil_mask) {
	float grass_wave = simplex_noise(wp * (detail_noise_scale * 0.55) + vec2(4.2, -3.1));
	float dirt_soft = fbm2(wp * (micro_grain_scale * 0.55) + vec2(-6.5, 11.2));
	return mix(grass_wave, dirt_soft, soil_mask);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	mat2 base_rot = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));

	float n_macro = fbm3(wp * macro_noise_scale);
	float n_mid = fbm3(base_rot * (wp * (macro_noise_scale * 2.6)) + vec2(11.4, -7.2));
	float n_detail = fbm2(base_rot * (wp * detail_noise_scale) + vec2(-4.8, 6.3));
	float n_soft_grain = simplex_noise(base_rot * (wp * micro_grain_scale) + vec2(3.1, 8.7));

	vec3 grass_col = mix(grass_deep_shade.rgb, grass_warm_moss.rgb, smoothstep(0.24, 0.74, n_macro));
	float sunlit_spots = smoothstep(0.54, 0.84, n_macro * 0.58 + n_mid * 0.42);
	grass_col = mix(grass_col, grass_sunlit_patch.rgb, sunlit_spots * 0.62);
	grass_col *= mix(0.93, 1.06, n_detail * 0.78 + n_soft_grain * 0.22);

	float out_z = smoothstep(9.2, 15.8, abs(wp.y));
	float out_x = smoothstep(21.5, 30.0, abs(wp.x));
	float canopy_shade = clamp(max(out_z, out_x) + (n_mid - 0.5) * 0.26, 0.0, 1.0);
	grass_col = mix(grass_col, grass_forest_edge.rgb, canopy_shade * 0.76);

	float d_path = eval_path_sdf(wp);
	float edge_warp = (n_mid - 0.5) * 0.95 + (n_detail - 0.5) * 0.34;
	float warped_d = d_path + edge_warp;

	float soil_blend = 1.0 - smoothstep(-0.30, 0.85, warped_d);
	float worn_blend = 1.0 - smoothstep(-0.90, 0.20, d_path + (n_mid - 0.5) * 0.55 + (n_detail - 0.5) * 0.18);

	vec3 dirt_col = mix(dirt_edge_soil.rgb, dirt_main_ochre.rgb, smoothstep(0.18, 0.80, n_mid * 0.52 + worn_blend * 0.48));
	dirt_col = mix(dirt_col, dirt_worn_center.rgb, worn_blend * smoothstep(0.26, 0.78, n_macro) * 0.68);

	float soft_cobble_dabs = smoothstep(0.64, 0.86, simplex_noise(base_rot * (wp * 2.15) + vec2(4.2, -9.8)));
	dirt_col = mix(dirt_col, dirt_pebble_tint.rgb, soft_cobble_dabs * 0.30);
	dirt_col *= mix(0.94, 1.05, n_detail * 0.65 + n_soft_grain * 0.35);

	vec3 final_albedo = mix(grass_col, dirt_col, soil_blend);

	float eps = 0.24;
	float h0 = eval_soft_height(wp, soil_blend);
	float hx = eval_soft_height(wp + vec2(eps, 0.0), soil_blend);
	float hz = eval_soft_height(wp + vec2(0.0, eps), soil_blend);

	float bump_amp = mix(0.10, 0.36, soil_blend) * normal_strength;
	vec2 grad = vec2(hx - h0, hz - h0) * (bump_amp / eps);
	vec3 ts_normal = normalize(vec3(-grad.x, -grad.y, 1.0));
	NORMAL_MAP = ts_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;

	float rough_grass = clamp(grass_roughness_base + (0.5 - n_detail) * 0.10 + canopy_shade * 0.06, 0.78, 0.99);
	float rough_dirt = clamp(dirt_roughness_base + (0.5 - n_soft_grain) * 0.08 - soft_cobble_dabs * 0.04, 0.80, 0.99);

	ALBEDO = final_albedo;
	ROUGHNESS = mix(rough_grass, rough_dirt, soil_blend);
	SPECULAR = mix(0.14, 0.18, soil_blend);
	METALLIC = 0.0;
}
