
shader_type spatial;

render_mode cull_back;

#include "res://map/triplanar_mapping.gdshaderinc"

#define STYLIZED true

uniform sampler2D biome_texture;

uniform float slope_color_theshold: hint_range(0.0, 1.0) = 0.95;
uniform float slope_color_blend: hint_range(0.0, 1.0) = 0.1;
uniform float uv_blend_sharpness: hint_range(0.0, 1.0);

instance uniform vec3 biome_color: source_color;
instance uniform vec3 flat_color: source_color;
instance uniform vec3 steep_color: source_color;
instance uniform vec3 shore_color: source_color;
instance uniform vec3 water_color: source_color;
instance uniform float shore_height = 1.02;
instance uniform float water_height = 1.01;
instance uniform float wave_normal_strength: hint_range(0.1, 4.0) = 2.0;

uniform float wave_scale: hint_range(1.0, 100.0) = 45.0;
uniform float wave_speed: hint_range(0.0, 5.0) = 0.5;
uniform float wave_amplitude: hint_range(0.0, 0.1) = 0.0015;
uniform float wave_detail: hint_range(0.0, 2.0) = 0.7;
uniform float wave_sharpness: hint_range(0.0, 2.0) = 0.8;
uniform float wave_crest_breakup: hint_range(0.0, 2.0) = 0.35;
uniform float water_depth_range: hint_range(0.001, 0.1) = 0.025;
uniform float water_roughness: hint_range(0.0, 1.0) = 0.16;
uniform float water_specular: hint_range(0.0, 1.0) = 0.9;
uniform float fresnel_strength: hint_range(0.0, 1.0) = 0.35;
uniform float shallow_brightness: hint_range(0.5, 3.0) = 1.2;
uniform float shallow_saturation: hint_range(0.5, 3.0) = 1.15;
uniform float depth_color_contrast: hint_range(0.5, 3.0) = 1.3;
uniform float shore_transition_width: hint_range(0.001, 0.02) = 0.005;

const int NUM_WAVES = 8;
const vec3 SHALLOW_TINT = vec3(0.08, 0.52, 0.48);

varying float height;

#if STYLIZED
varying flat float biome_value;
#else
varying float biome_value;
#endif

varying vec3 water_position;

vec3 wave_direction(float index) {
	float z = 1.0 - 2.0 * (index + 0.5) / 8.0;
	float radius = sqrt(max(1.0 - z * z, 0.0) );
	float angle = index * 2.39996323;
	return vec3(cos(angle) * radius, sin(angle) * radius, z);
}

float wave_profile(float value) {
	float crest = pow(max(value, 0.0), mix(1.0, 2.5, wave_sharpness) );
	float trough = -pow(max(-value, 0.0), 0.8) * 0.55;
	return crest + trough;
}

float directional_wave(vec3 p, float index, float frequency, float speed, float phase_offset) {
	vec3 direction = wave_direction(index);
	vec3 reference = abs(direction.y) < 0.85 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
	vec3 tangent = normalize(cross(direction, reference) );
	vec3 bitangent = cross(direction, tangent);
	float longitudinal = dot(p, direction);
	float transverse = dot(p, tangent);
	float lateral = dot(p, bitangent);
	float phase = longitudinal * wave_scale * frequency;
	phase += transverse * wave_scale * 0.12 * frequency;
	float breakup = sin(lateral * wave_scale * 0.35 * frequency + TIME * speed * 0.3 + phase_offset);
	phase += breakup * wave_crest_breakup;
	float wave = sin(phase + TIME * speed + phase_offset);
	return wave_profile(wave);
}

float primary_wave(vec3 p, float index) {
	float frequency = 0.8 + fract(index * 0.6180339) * 0.35;
	float speed = wave_speed * (0.75 + fract(index * 0.4142135) * 0.5);
	float amplitude = 0.8 + fract(index * 0.7320508) * 0.4;
	float phase = index * 2.39996323;
	return directional_wave(p, index, frequency, speed, phase) * amplitude;
}

float secondary_wave(vec3 p, float index) {
	float frequency = 1.7 + fract(index * 0.6180339) * 0.65;
	float speed = wave_speed * (0.9 + fract(index * 0.4142135) * 0.6);
	float amplitude = 0.25 + fract(index * 0.7320508) * 0.2;
	float phase = index * 2.39996323 + 1.7;
	return directional_wave(p, index, frequency, speed, phase) * amplitude;
}

float water_waves(vec3 p) {
	p = normalize(p);
	float primary = 0.0;
	float secondary = 0.0;
	for (int i = 0; i < NUM_WAVES; i++) {
		primary += primary_wave(p, float(i));
	}
	primary /= 8.0;
	for (int i = 0; i < NUM_WAVES; i++) {
		secondary += secondary_wave(p, float(i));
	}
	secondary /= 8.0;
	float fine_detail = sin(primary * 11.0 + secondary * 7.0);
	return primary * 0.8 + secondary * 0.2 + fine_detail * wave_detail * 0.035;
}

vec3 calculate_wave_normal(vec3 vertex_position, vec3 surface_normal, float wave_height) {
	vec3 base_normal = normalize(surface_normal);
	vec3 dpdx = dFdx(vertex_position);
	vec3 dpdy = dFdy(vertex_position);
	float dhdx = dFdx(wave_height);
	float dhdy = dFdy(wave_height);
	vec3 displaced_dx = dpdx + base_normal * dhdx * wave_normal_strength;
	vec3 displaced_dy = dpdy + base_normal * dhdy * wave_normal_strength;
	return -normalize(cross(displaced_dx, displaced_dy) );
}

float calculate_water_depth(float surface_height) {
	return clamp( (water_height - surface_height) / water_depth_range, 0.0, 1.0);
}

float calculate_shore_transition(float surface_height) {
	return smoothstep(water_height - shore_transition_width, water_height, surface_height);
}

vec3 calculate_water_color(float water_depth, float waves) {
	float depth_factor = pow(water_depth, depth_color_contrast);
	vec3 shallow_color = mix(water_color, SHALLOW_TINT, 0.7);
	vec3 deep_color = water_color;
	vec3 water_base = mix(shallow_color, deep_color, depth_factor);
	float luminance = dot(water_base, vec3(0.299, 0.587, 0.114) );
	water_base = mix(vec3(luminance), water_base, mix(1.0, shallow_saturation, 1.0 - water_depth) );
	water_base *= mix(shallow_brightness, 1.0, water_depth);
	float wave_highlight = smoothstep(-0.1, 0.75, waves);
	water_base *= mix(0.85, 1.15, wave_highlight);
	return water_base;
}

vec3 apply_water_fresnel(vec3 water_base, vec3 surface_normal, vec3 view_direction) {
	float ndotv = clamp(dot(surface_normal, view_direction), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, 4.0);
	return mix(water_base, vec3(0.65, 0.82, 0.9), fresnel * fresnel_strength);
}

vec3 calculate_terrain_color(float flatness, float biome) {
	vec3 terrain_color = mix(steep_color, flat_color, flatness);
	terrain_color = mix(terrain_color, biome_color, biome);
	return terrain_color;
}

void vertex() {
	height = length(VERTEX);
	vec3 uv_power_normal = to_uv_power_normal(NORMAL, uv_blend_sharpness);
	biome_value = clamp(triplanar_texture(biome_texture, uv_power_normal, VERTEX).r, 0.0, 1.0);
	water_position = VERTEX;
	VERTEX = normalize(VERTEX) * max(height, water_height);
}

void fragment() {
#if STYLIZED
	NORMAL = -normalize(cross(dFdx(VERTEX), dFdy(VERTEX) ) );
#endif
	if (height < water_height) {
		vec3 sphere_position = normalize(water_position);
		float shore_transition = calculate_shore_transition(height);
		float water_influence = 1.0 - shore_transition;
		float waves = water_waves(sphere_position);
		float wave_height = waves * wave_amplitude * water_influence;
		vec3 base_normal = NORMAL;
		vec3 wave_normal = calculate_wave_normal(VERTEX, base_normal, wave_height);
		NORMAL = normalize(mix(base_normal, wave_normal, water_influence));
		float water_depth = calculate_water_depth(height);
		vec3 water_base = calculate_water_color(water_depth, waves);
		water_base = apply_water_fresnel(water_base, NORMAL, VIEW);
		ALBEDO = mix(shore_color, water_base, water_influence);
		ROUGHNESS = mix(0.8, water_roughness, water_influence);
		SPECULAR = water_specular * water_influence;
	} else {
		float flatness = dot(NORMAL, normalize(VERTEX - NODE_POSITION_VIEW) );
		flatness = smoothstep(slope_color_theshold, slope_color_theshold + slope_color_blend, flatness);
		vec3 terrain_color = calculate_terrain_color(flatness, biome_value);
		ALBEDO = height < shore_height ? shore_color : terrain_color;
	}
}
