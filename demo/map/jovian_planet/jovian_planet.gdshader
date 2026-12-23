
shader_type spatial;

#include "res://map/planet/atmosphere.gdshaderinc"

uniform sampler2D gas_texture: filter_nearest, repeat_enable;

instance uniform vec3 primary_color: source_color;
instance uniform vec3 secondary_color: source_color;

uniform float gas_speed: hint_range(0.0, 3.0) = 0.25;
uniform float turbulence: hint_range(0.0, 0.2) = 0.045;
uniform float turbulence_speed: hint_range(0.0, 5.0) = 0.6;
uniform float turbulence_scale: hint_range(1.0, 30.0) = 8.0;
uniform float atmosphere_glow: hint_range(0.0, 100.0) = 50.0;
uniform float rim_strength: hint_range(0.0, 10.0) = 0.0;

uniform vec3 lightning_color: source_color = vec3(0.55, 0.75, 1.0);
uniform vec3 lightning_core_color: source_color = vec3(0.9, 0.95, 1.0);
uniform float lightning_intensity: hint_range(0.0, 20.0) = 8.0;
uniform float lightning_glow: hint_range(0.0, 5.0) = 1.5;
uniform float lightning_width: hint_range(0.001, 0.05) = 0.008;
uniform float lightning_density: hint_range(0.0, 0.2) = 0.035;
uniform float storm_threshold: hint_range(0.0, 1.0) = 0.5;
uniform float average_wait: hint_range(0.5, 30.0) = 9.0;
uniform float wait_variation: hint_range(0.0, 1.0) = 0.75;
uniform float strike_duration: hint_range(0.02, 1.0) = 0.16;
uniform float strike_variation: hint_range(0.0, 1.0) = 0.5;
uniform float active_storms: hint_range(0.01, 1.0) = 0.12;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21) );
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise21(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0) );
	float c = hash21(i + vec2(0.0, 1.0) );
	float d = hash21(i + vec2(1.0, 1.0) );
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec2 gas_warp(vec2 uv) {
	float t = TIME * turbulence_speed;
	// Horizontal periodic coordinates
	float angle = uv.x * TAU;
	vec2 periodic_uv = vec2(cos(angle), sin(angle));
	// Keep horizontal and vertical noise scales consistent
	float sx = turbulence_scale / TAU;
	float sy = turbulence_scale;
	float large = noise21(vec2(periodic_uv.x * sx, uv.y * sy) + vec2(t * 0.35, t * 0.12) );
	float large2 = noise21(vec2(periodic_uv.y * sx, uv.y * sy) + vec2(-t * 0.2, t * 0.3) );
	float small = noise21(vec2(periodic_uv.x * sx, uv.y * sy) * 3.0 + vec2(t * 0.5, -t * 0.4));
	vec2 warp = vec2(large - 0.5, large2 - 0.5) * 2.0;
	warp += vec2(small - 0.5, noise21(vec2(periodic_uv.y * sx, uv.y * sy) * 2.5 + t) - 0.5) * 0.5;
	return warp;
}

vec2 animate_gas_uv(vec2 uv) {
	return uv + 0.15 * TIME * gas_speed + gas_warp(uv) * turbulence;
}

float trunk_x(float y, float seed) {
	return 0.5 + 0.10 * sin(y * 18.0 + seed * 6.0) + 0.04 * sin(y * 43.0 + seed * 11.0) + 0.015 * sin(y * 95.0 + seed * 17.0);
}

float segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

vec2 lightning_bolt(vec2 uv, float seed) {
	float x = trunk_x(uv.y, seed);
	float trunk_dist = abs(uv.x - x);
	float y1 = 0.25;
	float y2 = 0.48;
	float y3 = 0.70;
	float x1 = trunk_x(y1, seed);
	float x2 = trunk_x(y2, seed);
	float x3 = trunk_x(y3, seed);
	float r1 = hash21(vec2(seed, 1.0) );
	float r2 = hash21(vec2(seed, 2.0) );
	float r3 = hash21(vec2(seed, 3.0) );
	float r4 = hash21(vec2(seed, 4.0) );
	float b1 = segment_distance(uv, vec2(x1, y1), vec2(x1 - 0.25 - r1 * 0.15, y1 + 0.20) );
	float b2 = segment_distance(uv, vec2(x2, y2), vec2(x2 + 0.25 + r2 * 0.15, y2 + 0.18) );
	float b3 = segment_distance(uv, vec2(x2, y2), vec2(x2 - 0.22 - r3 * 0.12, y2 - 0.17) );
	float b4 = segment_distance(uv, vec2(x3, y3), vec2(x3 + 0.20 + r4 * 0.15, y3 - 0.20) );
	float branches = min(min(b1, b2), min(b3, b4) );
	float distance_to_bolt = min(trunk_dist, branches);
	float core = 1.0 - smoothstep(lightning_width * 0.3, lightning_width, distance_to_bolt);
	float glow = 1.0 - smoothstep(lightning_width, lightning_width * 5.0, distance_to_bolt);
	return vec2(core, glow);
}

// Randomized lightning scheduling
float cell_flash(float seed) {
	float clock = TIME + seed * 137.17;
	float wait = average_wait * mix(1.0 - wait_variation, 1.0 + wait_variation, hash21(vec2(seed, 17.0)));
	float cycle = floor(clock / wait);
	float local_time = mod(clock, wait);
	float chance = hash21(vec2(seed, cycle + 31.7) );
	if (chance > active_storms)
		return 0.0;
	float duration = strike_duration * mix(1.0 - strike_variation, 1.0 + strike_variation, hash21(vec2(seed, cycle + 73.2)));
	float progress = local_time / duration;
	float flash = exp(-progress * 8.0);
	float secondary = 0.0;
	if (progress > 0.25 && progress < 0.65)
		secondary = 0.45 * exp(-pow( (progress - 0.4) * 18.0, 2.0) );
	return clamp(flash + secondary, 0.0, 1.0);
}

void fragment() {
	// Animated atmospheric sampling
	vec2 gas_uv = animate_gas_uv(UV);
	float vorticity = texture(gas_texture, gas_uv).x;
	vec3 planet_color = mix(primary_color, secondary_color, vorticity);
	// Storm cells
	vec2 grid = vec2(18.0, 10.0);
	vec2 scaled_uv = UV * grid;
	vec2 cell = floor(scaled_uv);
	vec2 local_uv = fract(scaled_uv);
	cell.x = mod(cell.x, grid.x);
	float seed = hash21(cell + vec2(17.3, 41.7) );
	float selected = step(1.0 - lightning_density, seed);
	float storm_mask = smoothstep(storm_threshold, storm_threshold + 0.2, vorticity);
	float flash = cell_flash(seed);
	// Branching lightning
	vec2 bolt = lightning_bolt(local_uv, seed * 100.0);
	float activity = selected * storm_mask * flash;
	float core = bolt.x * activity;
	float glow = bolt.y * activity;
	ALBEDO = planet_color + lightning_color * glow * 0.15 + lightning_core_color * core * 0.5;
	ALBEDO *= 1.0 + atmosphere_glow * calculate_atmosphere_fresnel(rim_strength, NORMAL, VIEW);
	EMISSION = lightning_color * glow * lightning_glow + lightning_core_color * core * lightning_intensity;
}