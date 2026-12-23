@tool
class_name Moon extends Planet

enum Surface {
	NONE,
	CRATERS,
	CRACKS
}

const MIN_TEMPERATURE := 0.0
const MAX_TEMPERATURE := 1.0
const MIN_SHININESS := 0.0
const MAX_SHININESS := 0.5
const TEMPERATURE_COLOR_GRADIENT := preload("res://map/moon/temperature_color_gradient.tres")
const MESH_CRATERS := preload("res://map/moon/craters/mesh_medium.res")
const MESH_CRACKS := preload("res://map/moon/cracks/mesh_medium.res")
const MESHES: Array[Mesh] = [null, MESH_CRATERS, MESH_CRACKS]

@export var surface := Surface.NONE:
	set = set_surface
## Used to represent ice (cold) or iron (hot)
@export_range(0.0, 0.5, 0.01) var shininess := 0.0:
	set = set_shininess
@export_range(0.0, 1.0, 0.01) var temperature := 0.0:
	set = set_temperature
@export var structure: Node3D

func get_color() -> Color:
	return TEMPERATURE_COLOR_GRADIENT.sample(temperature)

func set_surface(new_surface: Surface) -> void:
	surface = clampi(new_surface, Surface.NONE, Surface.CRACKS) as Surface
	mesh_instance.mesh = MESHES[surface]

func set_temperature(new_temperature: float) -> void:
	temperature = clampf(new_temperature, MIN_TEMPERATURE, MAX_TEMPERATURE)
	mesh_instance.set_instance_shader_parameter(&"color", get_color() )

func set_shininess(new_shininess: float) -> void:
	shininess = clampf(new_shininess, MIN_SHININESS, MAX_SHININESS)
	mesh_instance.set_instance_shader_parameter(&"shininess", shininess)

func generate_from_map() -> void:
	super()
	#
	surface = rng.randi_range(1, MESHES.size() - 1) as Surface
	temperature = generate_randf_range("min_temperature", "max_temperature", MIN_TEMPERATURE, MAX_TEMPERATURE)
	shininess = generate_randf_range("min_shininess", "max_shininess", MIN_SHININESS, MAX_SHININESS)
