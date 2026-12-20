
shader_type spatial;

render_mode unshaded;

const float G_M = 0.5;
const float SCHWARZCHILD_RADIUS = 0.31;
const float MIN_DT = 0.04;
const float MAX_DT = 0.35;
const float RAY_ESCAPE_RADIUS = 3.0;
const float ANIMATION_PERIOD = 1.0;
const float ACCRETION_DISK_OUTER_RADIUS = 1.0;
const float ACCRETION_DISK_INNER_RADIUS = 0.5;
const int NUM_TIME_STEPS = 24;

uniform sampler2D SCREEN_TEXTURE: hint_screen_texture;
uniform sampler2D accretion_disk_texture: filter_linear, repeat_enable;

instance uniform float accretion_disk_light_glow = 5.0;
instance uniform float accretion_disk_edge_brightness: hint_range(0.0, 2.0) = 0.35;
instance uniform vec3 accretion_disk_light_color: source_color = vec3(0.0, 1.0, 5.0);
instance uniform float accretion_disk_start_rotation = 0.5;
instance uniform float accretion_disk_rotation_speed: hint_range(-1.0, 1.0) = 1.0;
instance uniform float accretion_disk_light_dropoff: hint_range(2.0, 100.0) = 4.0;
instance uniform float accretion_disk_thickness: hint_range(0.01, 0.3) = 0.12;
instance uniform float accretion_disk_density: hint_range(0.1, 5.0) = 1.5;

varying vec3 local_position;
varying vec3 local_camera_position;

struct LightRay {
	vec3 previous_position;
	vec3 position;
	vec3 velocity;
	float r;
	float dt;
};

vec2 rotate_2d(vec2 position, float theta) {
	float c = cos(theta);
	float s = sin(theta);
	return mat2(vec2(c, s), vec2(-s, c)) * position;
}

LightRay raymarch(LightRay ray) {
	ray.previous_position = ray.position;
	float inv_r = inversesqrt(max(dot(ray.position, ray.position), 0.000001) );
	ray.r = 1.0 / inv_r;
	// Adaptive gravitational integration.
	ray.dt = clamp(ray.r * 0.12, MIN_DT, MAX_DT);
	vec3 acceleration = -G_M * ray.position * inv_r * inv_r * inv_r;
	ray.velocity += acceleration * ray.dt;
	ray.position += ray.velocity * ray.dt;
	ray.r = length(ray.position);
	return ray;
}

vec3 calculate_accretion_disk_light(vec3 position, float r, float path_length, float t1, float t2, float blend) {
	// Orbital rotation.
	float orbital_velocity = sqrt(G_M / (r * r * r));
	vec2 xy = position.xz / (2.0 * ACCRETION_DISK_OUTER_RADIUS);
	float rotation1 = (accretion_disk_start_rotation + accretion_disk_rotation_speed * t1) * orbital_velocity;
	float rotation2 = (accretion_disk_start_rotation + accretion_disk_rotation_speed * t2) * orbital_velocity;
	// Seamless dual-oscillator animation.
	vec2 xy1 = rotate_2d(xy, rotation1) + 0.5;
	vec2 xy2 = rotate_2d(xy, rotation2) + 0.5;
	float brightness1 = texture(accretion_disk_texture, xy1).r;
	float brightness2 = texture(accretion_disk_texture, xy2).r;
	float brightness = mix(brightness1, brightness2, blend);
	// Radial brightness distribution.
	float radial_glow = exp( (ACCRETION_DISK_INNER_RADIUS - r) * min(accretion_disk_light_dropoff, 12.0) );
	// Smooth radial boundaries.
	float inner_edge = smoothstep(SCHWARZCHILD_RADIUS, SCHWARZCHILD_RADIUS + 0.12, r);
	float outer_edge = 1.0 - smoothstep(ACCRETION_DISK_OUTER_RADIUS - 0.12, ACCRETION_DISK_OUTER_RADIUS, r);
	// Independent edge brightness.
	float edge_brightness = max(radial_glow, accretion_disk_edge_brightness);
	float radial_brightness = edge_brightness * inner_edge * outer_edge;
	// Integrated volumetric density.
	float density = 1.0 - exp(-path_length * accretion_disk_density / accretion_disk_thickness);
	// Apparent depth from viewing angle.
	float depth_factor = clamp(path_length / (2.0 * accretion_disk_thickness), 0.0, 3.0);
	brightness *= accretion_disk_light_glow;
	brightness *= radial_brightness;
	brightness *= density;
	brightness *= min(depth_factor, 2.0);
	return accretion_disk_light_color * brightness;
}

vec3 intersect_accretion_disk(vec3 ray_from, vec3 ray_to, float t1, float t2, float blend) {
	float half_thickness = accretion_disk_thickness * 2.0;
	float delta_y = ray_to.y - ray_from.y;
	float t_enter = 0.0;
	float t_exit = 1.0;
	// Find entry and exit points through the disk thickness.
	if (abs(delta_y) > 0.00001) {
		float t1 = (-half_thickness - ray_from.y) / delta_y;
		float t2 = (half_thickness - ray_from.y) / delta_y;
		t_enter = max(0.0, min(t1, t2) );
		t_exit = min(1.0, max(t1, t2) );
	} else if (abs(ray_from.y) > half_thickness) {
		return vec3(0.0);
	}
	if (t_enter >= t_exit) return vec3(0.0);
	// Sample the middle of the actual volume intersection.
	float center_t = (t_enter + t_exit) * 0.5;
	vec3 center_position = mix(ray_from, ray_to, center_t);
	float r = length(center_position.xz);
	if (r <= SCHWARZCHILD_RADIUS || r >= ACCRETION_DISK_OUTER_RADIUS) {
		return vec3(0.0);
	}
	// Actual distance travelled inside the volume.
	float path_length = length(ray_to - ray_from) * (t_exit - t_enter);
	// Integrate density over the volume.
	float density = 1.0 - exp(
		-path_length * accretion_disk_density / accretion_disk_thickness
	);
	// Evaluate disk lighting.
	vec3 light = calculate_accretion_disk_light(center_position, r, path_length, t1, t2, blend);
	return light * density / max(1.0 - exp(-path_length * accretion_disk_density / accretion_disk_thickness), 0.0001);
}

void vertex() {
	local_position = VERTEX;
	local_camera_position = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	ALPHA = 1.0;
	ALBEDO = vec3(0.0);
	// Calculate animation values once per fragment.
	float t1 = mod(TIME, ANIMATION_PERIOD);
	float t2 = mod(TIME + 0.5 * ANIMATION_PERIOD, ANIMATION_PERIOD);
	float blend = 0.5 + 0.5 * cos(TAU * t1 / ANIMATION_PERIOD);
	LightRay ray;
	ray.position = local_position;
	ray.velocity = normalize(local_position - local_camera_position);
	// Gravitational raymarching
	for (int i = 0; i < NUM_TIME_STEPS; ++i) {
		ray = raymarch(ray);
		// Integrate the volumetric accretion disk
		ALBEDO += intersect_accretion_disk(ray.previous_position, ray.position, t1, t2, blend);
		// Event horizon
		if (ray.r <= SCHWARZCHILD_RADIUS) break;
		// Early termination for escaping rays
		if (ray.r > RAY_ESCAPE_RADIUS && dot(ray.position, ray.velocity) > 0.0) break;
	}
	if (ray.r > SCHWARZCHILD_RADIUS) {
		ALBEDO += texture(SCREEN_TEXTURE, SCREEN_UV).rgb;
	}
}
