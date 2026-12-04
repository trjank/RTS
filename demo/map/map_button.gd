class_name MapButton extends Button

const ICONS: Dictionary[String, Texture2D] = {
	"Star": null,
	"Planet": null,
}

var map: Map:
	set = set_map

static func create() -> MapButton:
	return preload("res://map/map_button.tscn").instantiate()

func set_map(new_map: Map) -> void:
	map = new_map
	text = map.display_name if map != null else ""
	icon = ICONS.get(map.subtype) if map != null else null
