float hash_noise(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1) );
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z) );
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash_noise(i + vec3(0.0, 0.0, 0.0) );
	float n100 = hash_noise(i + vec3(1.0, 0.0, 0.0) );
	float n010 = hash_noise(i + vec3(0.0, 1.0, 0.0) );
	float n110 = hash_noise(i + vec3(1.0, 1.0, 0.0) );
	float n001 = hash_noise(i + vec3(0.0, 0.0, 1.0) );
	float n101 = hash_noise(i + vec3(1.0, 0.0, 1.0) );
	float n011 = hash_noise(i + vec3(0.0, 1.0, 1.0) );
	float n111 = hash_noise(i + vec3(1.0, 1.0, 1.0) );
	float x00 = mix(n000, n100, f.x);
	float x10 = mix(n010, n110, f.x);
	float x01 = mix(n001, n101, f.x);
	float x11 = mix(n011, n111, f.x);
	float y0 = mix(x00, x10, f.y);
	float y1 = mix(x01, x11, f.y);
	return mix(y0, y1, f.z);
}

float atmosphere_noise(vec3 position, float noise_scale, float noise_speed) {
	vec3 p = position * noise_scale + vec3(TIME * noise_speed);
	float primary = value_noise(p);
	float secondary = value_noise(p * 2.03 + vec3(17.3, 31.7, 11.9) );
	return primary * 0.75 + secondary * 0.25;
}

float calculate_world_depth(float depth, vec2 screen_uv, mat4 inv_projection_matrix) {
	vec3 normalized_device_coordinates = vec3(2.0 * screen_uv - 1.0, depth);
	vec4 view = inv_projection_matrix * vec4(normalized_device_coordinates, 1.0);
	return -view.z / view.w;
}

float calculate_atmosphere_density(float base_density, float noise_scale, float noise_speed, float noise_strength, vec3 position) {
	float noise_value = atmosphere_noise(position, noise_scale, noise_speed);
	float density_variation = mix(1.0 - noise_strength, 1.0 + noise_strength, noise_value);
	return base_density * density_variation;
}

float calculate_atmosphere(float local_density, sampler2D depth_texture, vec2 screen_uv, vec3 frag_coord, mat4 inv_projection_matrix) {
	// Depth texture can be added with: uniform sampler2D DEPTH_TEXTURE: hint_depth_texture;
	float mesh_depth = calculate_world_depth(texture(depth_texture, screen_uv).x, screen_uv, inv_projection_matrix);
	float atmosphere_depth = calculate_world_depth(frag_coord.z, screen_uv, inv_projection_matrix);
	float light_travel_depth = max(mesh_depth - atmosphere_depth, 0.0);
	return 1.0 - exp(-light_travel_depth * local_density);
}

float calculate_atmosphere_fresnel(float rim_strength, vec3 normal, vec3 view) {
	float fresnel = -dot(normal, view) * rim_strength;
	return rim_strength * exp(fresnel);
}

vec4 calculate_atmosphere_color(float atmosphere, float rim_strength, vec3 base_color, vec3 normal, vec3 view) {
	float fresnel = calculate_atmosphere_fresnel(rim_strength, normal, view);
	return vec4(base_color * (atmosphere + fresnel), clamp(atmosphere, 0.0, 1.0) );
}

vec3 calculate_atmosphere_light(float glint, float glint_concentration, vec3 light_color, vec3 direct_color, vec3 indirect_color, vec3 light, vec3 normal, float attenuation) {
	float intensity = max(dot(light, normal), 0.0);
	vec3 scatter_light = intensity * mix(indirect_color, direct_color, intensity);
	vec3 glint_light = glint * pow(intensity, glint_concentration) * light_color;
	return attenuation * (scatter_light + glint_light);
}