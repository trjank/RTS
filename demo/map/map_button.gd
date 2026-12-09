class_name MapButton extends Button

const ICONS: Dictionary[String, Texture2D] = {
	"Star": preload("res://icons/star.png"),
	"Planet": null,
}

var map: Map:
	set = set_map

static func create() -> MapButton:
	return preload("res://map/map_button.tscn").instantiate()

func set_map(new_map: Map) -> void:
	map = new_map
	text = map.display_name if map != null else "Unnamed"
	icon = ICONS.get(map.subtype) if map != null else null
