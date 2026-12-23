shader_type spatial;

#include "atmosphere.gdshaderinc"

uniform float noise_scale: hint_range(0.1, 20.0) = 3.0;
uniform float noise_strength: hint_range(0.0, 1.0) = 0.35;
uniform float noise_speed: hint_range(0.0, 2.0) = 0.05;
uniform float glint: hint_range(0.0, 1.0) = 0.02;
uniform float glint_concentration: hint_range(0.0, 100.0) = 10.0;
uniform vec3 direct_light_color: source_color = vec3(1.0);
uniform vec3 indirect_light_color: source_color = vec3(1.0, 0.0, 0.0);

instance uniform float rim_strength: hint_range(0.0, 10.0) = 0.0;
instance uniform float density: hint_range(0.0, 10.0) = 1.0;
instance uniform vec3 color: source_color = vec3(1.0);

varying vec3 position;

void vertex() {
	position = VERTEX;
}

void fragment() {
	float local_density = calculate_atmosphere_density(density, noise_scale, noise_speed, noise_strength, position);
	vec4 atmosphere_color = calculate_atmosphere_color(local_density, rim_strength, color, NORMAL, VIEW);
	ALBEDO = atmosphere_color.rgb;
	ALPHA = atmosphere_color.a;
}

void light() {
	DIFFUSE_LIGHT += calculate_atmosphere_light(glint, glint_concentration, color, direct_light_color, indirect_light_color, LIGHT, NORMAL, ATTENUATION);
}
