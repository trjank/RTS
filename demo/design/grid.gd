class_name Grid extends MeshInstance3D

signal resized(new_size: Vector2i)
signal ship_changed(grid: Grid)
signal save_changed(some_ship: ShipData, saved: bool)

const MIN_GRID_SIZE := Vector2i.ONE
const MAX_CACHE_SIZE := 30
const RECALCULATE_ERROR := -1

@export var center_marker: MeshInstance3D

var _parts: Node3D
var _parts_cache: Dictionary[ShipData, Node3D] = {}
var _error_cache: Dictionary[ShipData, int] = {}

var size: Vector2i:
	set = set_size
var ship: ShipData:
	set = set_ship

func _ready() -> void:
	size = MIN_GRID_SIZE

func is_cached(which_ship := ship) -> bool:
	return which_ship in _parts_cache

func get_center() -> Vector3:
	return 0.5 * Measurement.METERS_PER_TILE * Vector3(size.x, 0.0, size.y)

func get_global_center() -> Vector3:
	return to_global(get_center() )

func set_size(new_size: Vector2i) -> void:
	new_size = new_size.max(MIN_GRID_SIZE)
	if size == new_size:
		return
	size = new_size
	update_ui()
	resized.emit(new_size)

func set_ship(new_ship: ShipData) -> void:
	if new_ship == ship:
		return
	if ship != null:
		_clear_ship()
	ship = new_ship
	_load_ship()
	ship_changed.emit(self)

func update_ui() -> void:
	if not is_node_ready():
		return
	var center := get_center()
	center_marker.position = center
	mesh.center_offset = center
	mesh.size = Measurement.METERS_PER_TILE * size
	set_instance_shader_parameter("num_tiles", Vector2(size) )

## Used in case that parts are modified or reparented outside this class
func force_recalculate_error() -> void:
	_update_error(RECALCULATE_ERROR)

func cache() -> bool:
	return ship != null and _parts != null and _pop_cache() and _parts_cache.set(ship, _parts)

func _pop_cache() -> bool:
	return _parts_cache.size() < MAX_CACHE_SIZE or _parts_cache.erase(_find_ship_to_pop() )

func _find_ship_to_pop() -> ShipData:
	# TODO: Make this use a priority queue
	for ship_data in _parts_cache:
		return ship_data
	return null

func uncache(ship_data := ship) -> void:
	if not ship_data in _parts_cache:
		return
	_delete_cached_ship(ship_data)
	_parts_cache.erase(ship_data)

func clear_cache() -> void:
	for ship_data in _parts_cache:
		_delete_cached_ship(ship_data)
	_parts_cache.clear()

func add_part(part: Node) -> void:
	if ship == null or not part is PartHitbox:
		return part.queue_free()
	part.reparent(_parts)
	_update_error(RECALCULATE_ERROR)

func save(lazy := true) -> int:
	if ship == null:
		return ShipData.PartError.OK
	if lazy and _error_cache[ship] != RECALCULATE_ERROR:
		return _error_cache[ship]
	ship.clear()
	var error_flags := _assemble_ship()
	_update_error(error_flags)
	return error_flags

func _assemble_ship() -> int:
	var error_flags: int = ShipData.PartError.OK
	#
	for node in _parts.get_children():
		error_flags |= _save_part(node)
	if not ship.are_parts_connected():
		error_flags |= ShipData.PartError.UNCONNECTED
	return error_flags

func sync(lazy := true) -> void:
	if ship == null or (lazy and _error_cache.get(ship, RECALCULATE_ERROR) != RECALCULATE_ERROR):
		return
	var parts := Node3D.new()
	add_child(parts, false, INTERNAL_MODE_BACK)
	if _parts != null:
		_parts.queue_free()
	if ship in _parts_cache:
		_parts_cache[ship] = parts
	_parts = parts
	_rebuild_ship()

func _rebuild_ship() -> void:
	for part in ship.get_parts():
		_load_part(part)
	_update_error(ShipData.PartError.OK)

func _clear_ship() -> void:
	if ship in _parts_cache:
		Main.toggle_node(_parts, false)
	else:
		_delete_ship()
	ship.resized.disconnect(set_size)
	_parts = null

func _load_ship() -> void:
	if ship == null:
		return set_size(Vector2i.ZERO)
	if ship in _parts_cache:
		_show_cached_ship()
	else:
		sync()
	ship.resized.connect(set_size)
	size = ship.grid_size

func _delete_ship() -> void:
	_parts.queue_free()
	_error_cache.erase(ship)

func _delete_cached_ship(ship_data: ShipData) -> void:
	if ship_data == ship:
		return
	_parts_cache[ship_data].queue_free()
	_error_cache.erase(ship_data)

func _show_cached_ship() -> void:
	_parts = _parts_cache[ship]
	Main.toggle_node(_parts, true)

func _update_error(error: int) -> void:
	var saved := error == ShipData.PartError.OK
	_error_cache[ship] = error
	save_changed.emit(ship, saved)

func _save_part(part: PartHitbox) -> ShipData.PartError:
	var error := ship.add_part(part.data, part.get_top_left_corner(), part.discrete_rotation)
	part.overlapping = error == ShipData.PartError.OVERLAP
	return error

func _load_part(ship_part: ShipDataPart) -> void:
	var part := PartHitbox.create()
	var position_2d := Measurement.METERS_PER_TILE * ship_part.get_center()
	part.data = ship_part.get_data()
	_parts.add_child(part)
	part.discrete_rotation = ship_part.get_rotation()
	part.position.x = position_2d.x
	part.position.z = position_2d.y
