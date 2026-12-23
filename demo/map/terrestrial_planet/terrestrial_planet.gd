@tool
class_name TerrestrialPlanet extends Planet

enum Surface {
	NONE,
	MOUNTAINS,
	RIDGES,
	FRACTURES
}

const MIN_TEMPERATURE := 0.0
const MAX_TEMPERATURE := 1.0
const MIN_WATER_COVERAGE := 0.0
const MAX_WATER_COVERAGE := 1.0
const MIN_SHORE_SIZE := 0.0
const MAX_SHORE_SIZE := 0.1
const MIN_HEIGHT := 1.0
const MAX_HEIGHT := 1.1
const MIN_HUMIDITY := 0.0
const MAX_HUMIDITY := 1.0
const MESH_MOUNTAINS := preload("res://map/terrestrial_planet/mountains/mesh_medium.res")
const MESH_RIDGES := preload("res://map/terrestrial_planet/ridges/mesh_medium.res")
const MESH_FRACTURES := preload("res://map/terrestrial_planet/fractures/mesh_medium.res")
const MESHES: Array[Mesh] = [null, MESH_MOUNTAINS, MESH_RIDGES, MESH_FRACTURES]

@export_tool_button("Randomize") var button := generate_shader

@export var surface := Surface.NONE:
	set = set_surface
@export_range(0.0, 1.0, 0.01) var temperature := 0.0:
	set = set_temperature
@export_range(0.0, 1.0, 0.01) var humidity := 0.0:
	set = set_humidity
@export_range(0.0, 1.0, 0.01) var water_coverage := 0.0:
	set = set_water_coverage
@export_range(0.0, 0.1, 0.001) var shore_size := 0.0:
	set = set_shore_size
@export var biome: Biome
@export var atmosphere: MeshInstance3D

func get_water_height() -> float:
	return lerpf(MIN_HEIGHT, MAX_HEIGHT, water_coverage)

func set_surface(new_surface: Surface) -> void:
	surface = clampi(new_surface, Surface.NONE, Surface.FRACTURES) as Surface
	mesh_instance.mesh = MESHES[surface]

func set_temperature(new_temperature: float) -> void:
	temperature = clampf(new_temperature, MIN_TEMPERATURE, MAX_TEMPERATURE)
	biome = Biome.from_climate(temperature, humidity)

func set_humidity(new_humidity: float) -> void:
	humidity = clampf(new_humidity, MIN_HUMIDITY, MAX_HUMIDITY)
	biome = Biome.from_climate(temperature, humidity)

func set_shore_size(new_shore_size: float) -> void:
	shore_size = clampf(new_shore_size, MIN_SHORE_SIZE, MAX_SHORE_SIZE)
	mesh_instance.set_instance_shader_parameter(&"shore_height", get_water_height() + shore_size)

func set_water_coverage(new_water_coverage: float) -> void:
	water_coverage = clampf(new_water_coverage, MIN_WATER_COVERAGE, MAX_WATER_COVERAGE)
	var water_height := get_water_height()
	mesh_instance.set_instance_shader_parameter(&"water_depth_range", water_height - MIN_HEIGHT)
	mesh_instance.set_instance_shader_parameter(&"water_height", water_height)
	mesh_instance.set_instance_shader_parameter(&"shore_height", water_height + shore_size)

func generate_from_map() -> void:
	super()
	#
	surface = rng.randi_range(1, MESHES.size() - 1) as Surface
	temperature = generate_randf_range("min_temperature", "max_temperature", MIN_TEMPERATURE, MAX_TEMPERATURE)
	humidity = generate_randf_range("min_humidity", "max_humidity", MIN_HUMIDITY, MAX_HUMIDITY)
	generate_shader()

func generate_shader() -> void:
	if biome == null:
		return
	_generate_atmosphere_shader()
	_generate_surface_shader()

func _generate_atmosphere_shader() -> void:
	var atmosphere_density := biome.atmosphere_density_curve.sample(rng.randf() ) 
	atmosphere.visible = not is_zero_approx(atmosphere_density)
	atmosphere.set_instance_shader_parameter(&"density", atmosphere_density)
	atmosphere.set_instance_shader_parameter(&"color", biome.atmosphere_color_gradient.sample(rng.randf() ) )

func _generate_surface_shader() -> void:
	water_coverage = biome.water_coverage_curve.sample(rng.randf() )
	mesh_instance.set_instance_shader_parameter(&"biome_color", biome.biome_color_gradient.sample(rng.randf() ) )
	mesh_instance.set_instance_shader_parameter(&"flat_color", biome.flat_color_gradient.sample(rng.randf() ) )
	mesh_instance.set_instance_shader_parameter(&"steep_color", biome.steep_color_gradient.sample(rng.randf() ) )
	mesh_instance.set_instance_shader_parameter(&"shore_color", biome.shore_color_gradient.sample(rng.randf() ) )
	mesh_instance.set_instance_shader_parameter(&"water_color", biome.water_color_gradient.sample(rng.randf() ) )
