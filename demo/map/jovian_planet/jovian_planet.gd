@tool
class_name JovianPlanet extends Planet

const GAS_COLOR_GRADIENT := preload("res://map/jovian_planet/gas_color_gradient.tres")

@export_tool_button("Randomize") var button := generate_shader

@export var rings: MeshInstance3D

func generate_from_map() -> void:
	super()
	#
	generate_shader()

func generate_shader() -> void:
	mesh_instance.set_instance_shader_parameter(&"primary_color", GAS_COLOR_GRADIENT.sample(rng.randf() ) )
	rings.set_instance_shader_parameter(&"random_offset", rng.randf() )
