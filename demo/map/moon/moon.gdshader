shader_type spatial;

render_mode cull_back, depth_draw_opaque, fog_disabled;

#include "res://map/triplanar_mapping.gdshaderinc"

#define STYLIZED true

uniform float uv_blend_sharpness: hint_range(0.0, 1.0) = 0.0;
uniform float roughness: hint_range(0.0, 1.0) = 0.5;
uniform float specular: hint_range(0.0, 1.0) = 0.0;
uniform sampler2D rock_texture;

instance uniform float shininess: hint_range(0.0, 1.0, 0.1) = 0.0;
instance uniform vec3 color: source_color = vec3(1.0);

#if STYLIZED
varying flat vec3 rock_color;
#else
varying vec3 rock_color;
#endif

void vertex() {
	vec3 uv_power_normal = to_uv_power_normal(NORMAL, uv_blend_sharpness);
	rock_color = triplanar_texture(rock_texture, uv_power_normal, VERTEX).rgb;
}

void fragment() {
#if STYLIZED
	NORMAL = -normalize(cross(dFdx(VERTEX), dFdy(VERTEX) ) );
#endif
	ALBEDO = rock_color * color;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	METALLIC = shininess;
}