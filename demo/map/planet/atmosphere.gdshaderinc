
render_mode depth_draw_never, cull_back, fog_disabled;

#ifndef ATMOSPHERE_DEPTH_IS_CONSTANT
uniform sampler2D DEPTH_TEXTURE: hint_depth_texture;
#endif

uniform float noise_scale: hint_range(0.1, 20.0) = 3.0;
uniform float noise_strength: hint_range(0.0, 1.0) = 0.35;
uniform float noise_speed: hint_range(0.0, 2.0) = 0.05;
uniform float glint: hint_range(0.0, 0.1) = 0.02;
uniform float glint_concentration: hint_range(0.0, 100.0) = 10.0;
uniform vec3 direct_light_color: source_color = vec3(1.0);
uniform vec3 indirect_light_color: source_color = vec3(1.0, 0.0, 0.0);

instance uniform float rim_strength: hint_range(0.0, 10.0) = 0.0;
instance uniform float density: hint_range(0.0, 10.0) = 1.0;
instance uniform vec3 color: source_color = vec3(1.0);

float hash_noise(vec3 p) {
    p = fract(p * 0.3183099 + vec3(0.1));
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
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

float atmosphere_noise(vec3 position) {
    vec3 p = position * noise_scale + vec3(TIME * noise_speed);
    float primary = value_noise(p);
    float secondary = value_noise(p * 2.03 + vec3(17.3, 31.7, 11.9));
    return primary * 0.75 + secondary * 0.25;
}

float to_world_depth(float depth, vec2 screen_uv, mat4 inv_projection_matrix) {
    vec3 normalized_device_coordinates = vec3(2.0 * screen_uv - 1.0, depth);
    vec4 view = inv_projection_matrix * vec4(normalized_device_coordinates, 1.0);
    return -view.z / view.w;
}

void fragment() {
    vec3 world_position = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
    vec3 sphere_position = normalize(world_position - NODE_POSITION_WORLD);
    float noise_value = atmosphere_noise(sphere_position);
    float density_variation = mix(1.0 - noise_strength, 1.0 + noise_strength, noise_value);
    float local_density = density * density_variation;
#ifdef ATMOSPHERE_DEPTH_IS_CONSTANT
    float atmosphere = local_density;
#else
    float mesh_depth = to_world_depth(texture(DEPTH_TEXTURE, SCREEN_UV).x, SCREEN_UV, INV_PROJECTION_MATRIX);
    float atmosphere_depth = to_world_depth(FRAGCOORD.z, SCREEN_UV, INV_PROJECTION_MATRIX);
    float light_travel_depth = max(mesh_depth - atmosphere_depth, 0.0);
    float atmosphere = 1.0 - exp(-light_travel_depth * local_density);
#endif
    float rim_intensity = rim_strength * exp(-dot(NORMAL, VIEW) * rim_strength);
    ALBEDO = color * (atmosphere + rim_intensity);
    ALPHA = clamp(atmosphere, 0.0, 1.0);
}

void light() {
    float intensity = max(dot(LIGHT, NORMAL), 0.0);
    vec3 scatter_light = intensity * mix(indirect_light_color, direct_light_color, intensity);
    vec3 glint_light = glint * pow(intensity, glint_concentration) * LIGHT_COLOR;
    DIFFUSE_LIGHT += ATTENUATION * (scatter_light + glint_light);
}
