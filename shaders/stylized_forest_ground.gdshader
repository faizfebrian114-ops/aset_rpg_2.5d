shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Stylized 3D RPG World-Space Forest Ground & Organic Footpath Shader
// Smooth grid-free 2D Simplex Noise + rotated FBM octaves for hand-painted KayKit / Tunic / Zelda look.

group_uniforms grass_palette;
uniform vec4 grass_warm_moss : source_color = vec4(0.245, 0.435, 0.165, 1.0);
uniform vec4 grass_deep_shade : source_color = vec4(0.115, 0.255, 0.145, 1.0);
uniform vec4 grass_sunlit_patch : source_color = vec4(0.415, 0.545, 0.190, 1.0);
uniform vec4 grass_forest_edge : source_color = vec4(0.085, 0.190, 0.120, 1.0);

group_uniforms dirt_path_palette;
uniform vec4 dirt_edge_soil : source_color = vec4(0.320, 0.225, 0.145, 1.0);
uniform vec4 dirt_main_ochre : source_color = vec4(0.555, 0.405, 0.255, 1.0);
uniform vec4 dirt_worn_center : source_color = vec4(0.665, 0.515, 0.345, 1.0);
uniform vec4 dirt_pebble_tint : source_color = vec4(0.460, 0.425, 0.365, 1.0);
uniform vec4 campfire_ash_tint : source_color = vec4(0.155, 0.130, 0.110, 1.0);
uniform vec4 dungeon_cold_slate : source_color = vec4(0.285, 0.315, 0.355, 1.0);
uniform vec4 dungeon_damp_earth : source_color = vec4(0.215, 0.230, 0.260, 1.0);

group_uniforms surface_detail;
uniform float macro_noise_scale : hint_range(0.02, 0.5) = 0.10;
uniform float detail_noise_scale : hint_range(0.15, 4.0) = 0.65;
uniform float micro_grain_scale : hint_range(0.5, 8.0) = 2.4;
uniform float normal_strength : hint_range(0.0, 1.0) = 0.22;
uniform float grass_roughness_base : hint_range(0.5, 1.0) = 0.90;
uniform float dirt_roughness_base : hint_range(0.5, 1.0) = 0.93;

varying vec3 v_world_pos;

// Isotropic unit-length 2D gradient hash (free of sin() precision drift and grid artifacts)
vec2 grad2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	float ang = fract((p3.x + p3.y) * p3.z) * 6.28318530718;
	return vec2(cos(ang), sin(ang));
}

// Smooth C4-continuous 2D Simplex Noise mapped cleanly to [0.0, 1.0] (zero square grid/waffle lines)
float simplex_noise(vec2 p) {
	const float K1 = 0.366025404; // (sqrt(3) - 1) / 2
	const float K2 = 0.211324865; // (3 - sqrt(3)) / 6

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

// 3-octave FBM with inter-octave rotation matrix so no features align with world X/Z axes
float fbm3(vec2 p) {
	mat2 rot = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));
	float v = 0.57 * simplex_noise(p);
	p = rot * (p * 2.03) + vec2(17.3, 9.1);
	v += 0.29 * simplex_noise(p);
	p = rot * (p * 2.05) + vec2(5.7, 23.4);
	v += 0.14 * simplex_noise(p);
	return v;
}

// Lightweight 2-octave rotated FBM for soft hand-painted micro-undulation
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

// Continuous signed distance field for the 3-zone organic forest footpath:
//  - Open West Village Road passing straight through the West Border Gate (-24.4, 1.0) toward Oakvale Village (-38.0)
//  - Zone 1 Camp clearing pad around (-20.4, 0.8)
//  - Curved winding trail through Zone 2 (avoiding mid-trail boulders & trees naturally)
//  - Zone 3 Combat Clearing glade around (18.0, -0.2)
//  - Short worn sanctuary spur leading to Golden Treasure Chest dais at (22.8, -0.4)
//  - North Branch (-Z) heading from Zone 3 clearing toward the deep forest trail
//  - South Branch (+Z) heading from Zone 3 clearing toward the Ancient Crypt Dungeon entrance
float eval_path_sdf(vec2 p) {
	// 0. Open West Village Road running straight through the West Border Gate toward Desa Oakvale
	float d_west_road = sd_segment(p, vec2(-20.4, 0.9), vec2(-38.0, 1.0)) - 1.80;

	// 1. Zone 1 Camp circular pad
	float d_camp = length(p - vec2(-20.4, 0.8)) - 3.75;

	// 2. Smoothly curved Zone 2 footpath spine for x in [-20.4, 18.0]
	float clamped_x = clamp(p.x, -20.4, 18.0);
	float t_trail = clamp((clamped_x + 20.4) / 38.4, 0.0, 1.0);
	float camp_bias = 0.85 * (1.0 - smoothstep(0.0, 0.34, t_trail));
	float spine_z = camp_bias + sin(clamped_x * 0.19 + 0.52) * 0.88 - 0.14;
	float trail_half_w = 1.48 + 0.22 * sin(clamped_x * 0.27);
	float d_spine = length(p - vec2(clamped_x, spine_z)) - trail_half_w;

	// 3. Zone 3 Final Clearing circular dirt arena
	float d_clearing = length((p - vec2(17.9, -0.15)) * vec2(0.95, 1.05)) - 5.25;

	// 4. Approach lane to the Treasure Chest Stone Dais
	float d_altar = sd_segment(p, vec2(18.0, -0.2), vec2(22.9, -0.4)) - 1.55;

	// 5. Cabang Utara (-Z) extending ~10m playable northward and continuing into deep forest
	float z_north = clamp(p.y, -14.0, -3.2);
	float north_x = 17.85 + sin((z_north + 3.2) * 0.42) * 0.36;
	float north_half_w = mix(1.54, 1.30, smoothstep(-4.5, -13.5, z_north));
	float d_north_branch = length(p - vec2(north_x, z_north)) - north_half_w;

	// 6. Cabang Selatan (+Z) extending ~10.5m southward into the Ancient Crypt forecourt pad
	float z_south = clamp(p.y, 3.2, 11.8);
	float south_x = 17.95 + sin((z_south - 3.2) * 0.38) * 0.26;
	float d_south_branch = length(p - vec2(south_x, z_south)) - 1.56;
	float d_dungeon_pad = length((p - vec2(18.0, 10.55)) * vec2(0.88, 1.05)) - 2.45;

	float d = smin(d_camp, d_west_road, 1.45);
	d = smin(d, d_spine, 1.75);
	d = smin(d, d_clearing, 1.85);
	d = smin(d, d_altar, 1.15);
	d = smin(d, d_north_branch, 1.65);
	d = smin(d, d_south_branch, 1.65);
	d = smin(d, d_dungeon_pad, 1.35);
	return d;
}

// Smooth stylized surface height used for ultra-gentle hand-painted normal shading
float eval_soft_height(vec2 wp, float soil_mask) {
	float grass_wave = simplex_noise(wp * (detail_noise_scale * 0.55) + vec2(4.2, -3.1));
	float dirt_soft = fbm2(wp * (micro_grain_scale * 0.58) + vec2(-6.5, 11.2));
	return mix(grass_wave, dirt_soft, soil_mask);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 wp = v_world_pos.xz;
	mat2 base_rot = mat2(vec2(0.8, -0.6), vec2(0.6, 0.8));

	// Smooth world-space Simplex & rotated FBM fields (completely free of square grid patterns)
	float n_macro = fbm3(wp * macro_noise_scale);
	float n_mid = fbm3(base_rot * (wp * (macro_noise_scale * 2.6)) + vec2(11.4, -7.2));
	float n_detail = fbm2(base_rot * (wp * detail_noise_scale) + vec2(-4.8, 6.3));
	float n_soft_grain = simplex_noise(base_rot * (wp * micro_grain_scale) + vec2(3.1, 8.7));

	// 1. Rich Multi-Tone Stylized Grass Meadow (smooth organic color waves)
	vec3 grass_col = mix(grass_deep_shade.rgb, grass_warm_moss.rgb, smoothstep(0.24, 0.74, n_macro));
	float sunlit_spots = smoothstep(0.54, 0.84, n_macro * 0.58 + n_mid * 0.42);
	grass_col = mix(grass_col, grass_sunlit_patch.rgb, sunlit_spots * 0.62);

	// Soft painterly color variation without noisy speckles
	grass_col *= mix(0.93, 1.06, n_detail * 0.78 + n_soft_grain * 0.22);

	// Deepen outer woodland canopy margins so the playable glade & trail pop with strong contrast
	float base_z_limit = mix(6.1, 7.3, smoothstep(6.0, 12.0, wp.x));
	float branch_corridor = 1.0 - smoothstep(2.8, 6.6, abs(wp.x - 17.95));
	float z_limit = mix(base_z_limit, 12.4, branch_corridor);
	float out_z = smoothstep(z_limit - 1.2, z_limit + 4.8, abs(wp.y));
	float out_x = smoothstep(23.5, 31.0, abs(wp.x));
	float canopy_shade = clamp(max(out_z, out_x) + (n_mid - 0.5) * 0.28, 0.0, 1.0);
	grass_col = mix(grass_col, grass_forest_edge.rgb, canopy_shade * 0.78);

	// Blend damp, cool crypt-adjacent turf tint toward the southern dungeon approach
	float south_corridor_x = 1.0 - smoothstep(2.5, 5.4, abs(wp.x - 18.0));
	float south_crypt_t = smoothstep(4.8, 9.8, wp.y + (n_mid - 0.5) * 0.85) * south_corridor_x;
	grass_col = mix(grass_col, mix(grass_deep_shade.rgb, dungeon_damp_earth.rgb, 0.42), south_crypt_t * 0.48);

	// 2. Organic Curved Footpath Blending (SDF + smooth rotated FBM edge breakup)
	float d_path = eval_path_sdf(wp);
	float edge_warp = (n_mid - 0.5) * 1.15 + (n_detail - 0.5) * 0.38;
	float warped_d = d_path + edge_warp;

	float soil_blend = 1.0 - smoothstep(-0.34, 0.90, warped_d);
	float worn_blend = 1.0 - smoothstep(-0.85, 0.20, d_path + (n_mid - 0.5) * 0.62 + (n_detail - 0.5) * 0.20);

	// Soft hand-painted compacted dirt trail with subtle tonal mottling
	vec3 dirt_col = mix(dirt_edge_soil.rgb, dirt_main_ochre.rgb, smoothstep(0.18, 0.80, n_mid * 0.55 + worn_blend * 0.45));
	dirt_col = mix(dirt_col, dirt_worn_center.rgb, worn_blend * smoothstep(0.28, 0.78, n_macro) * 0.65);

	float soft_soil_dabs = smoothstep(0.68, 0.88, simplex_noise(base_rot * (wp * 1.95) + vec2(4.2, -9.8)));
	dirt_col = mix(dirt_col, dirt_pebble_tint.rgb, soft_soil_dabs * 0.24);
	dirt_col *= mix(0.94, 1.05, n_detail * 0.65 + n_soft_grain * 0.35);

	// Shift southern dungeon road end gradually into cool damp slate / ancient crypt earth
	vec3 cold_stone_col = mix(dungeon_damp_earth.rgb, dungeon_cold_slate.rgb, smoothstep(0.20, 0.80, n_mid * 0.58 + worn_blend * 0.42));
	cold_stone_col = mix(cold_stone_col, vec3(0.39, 0.42, 0.46), soft_soil_dabs * 0.34);
	dirt_col = mix(dirt_col, cold_stone_col, south_crypt_t * 0.84);

	// Soft moss-to-soil feathered blend along the footpath rim
	vec3 final_albedo = mix(grass_col, dirt_col, soil_blend);

	// 3. Subtle darkened hearth soil ring beneath Zone 1 Campfire (-21.8, -3.3)
	float d_fire = length(wp - vec2(-21.8, -3.3));
	float ash_mask = 1.0 - smoothstep(0.55, 1.45, d_fire + (n_detail - 0.5) * 0.28);
	final_albedo = mix(final_albedo, campfire_ash_tint.rgb, ash_mask * 0.72);

	// 4. Ultra-Soft Stylized Normal Map (nearly smooth on grass, gentle compacted earth on dirt)
	float eps = 0.24;
	float h0 = eval_soft_height(wp, soil_blend);
	float hx = eval_soft_height(wp + vec2(eps, 0.0), soil_blend);
	float hz = eval_soft_height(wp + vec2(0.0, eps), soil_blend);

	float bump_amp = mix(0.10, 0.42, soil_blend) * normal_strength;
	vec2 grad = vec2(hx - h0, hz - h0) * (bump_amp / eps);
	vec3 ts_normal = normalize(vec3(-grad.x, -grad.y, 1.0));
	NORMAL_MAP = ts_normal * 0.5 + 0.5;
	NORMAL_MAP_DEPTH = 1.0;

	// 5. Matte Stylized PBR Roughness & Low Specular (zero plastic glare)
	float rough_grass = clamp(grass_roughness_base + (0.5 - n_detail) * 0.10 + canopy_shade * 0.06, 0.78, 0.99);
	float rough_dirt = clamp(dirt_roughness_base + (0.5 - n_soft_grain) * 0.08 - soft_soil_dabs * 0.04, 0.80, 0.99);
	rough_dirt = mix(rough_dirt, 0.86, south_crypt_t * 0.45);

	ALBEDO = final_albedo;
	ROUGHNESS = mix(rough_grass, rough_dirt, soil_blend);
	SPECULAR = mix(0.14, 0.18, soil_blend);
	METALLIC = 0.0;
}
