class_name UnitFormation extends Node3D

signal formation_changed(new_formation: Formation)
signal action_changed(new_action: Action)

enum Action {
	NONE,
	MOVE,
	QUEUE_MOVE,
	TARGET,
	SNAP_TARGET
}
enum Formation {
	LINE = 2,
	V = 3,
	SMOOTH = 10,
	PRECISE = 30
}

const MOUSE_CURSORS: Dictionary[Action, Texture2D] = {
	Action.NONE: preload("res://icons/cursor_default.png"),
	Action.MOVE: preload("res://icons/cursor_move.png"),
	Action.QUEUE_MOVE: preload("res://icons/cursor_move.png"),
	Action.TARGET: preload("res://icons/cursor_target.png"),
	Action.SNAP_TARGET: preload("res://icons/cursor_target.png")
}
const MOUSE_CURSOR_CENTER := Vector2(16.0, 16.0)
const MAX_SELECTION_DISTANCE := 100.0
const MAX_CLEANUP_ITERATIONS := 10
const UNSTABLE_CURVE_LENGTH := 0.3
const NO_DIVIDE_ZERO := 0.001

@export var mouse_selection: MouseSelection
@export var multimesh_instance: MultiMeshInstance3D

var action := Action.NONE:
	set = set_action
var formation := Formation.LINE:
	set = set_formation

var _targets: Array[Target] = []
var _units: Array[RadarSignature] = []
var _sort_axis := Vector3.RIGHT
var _center_targets := Vector3.ZERO
var _center_units := Vector3.ZERO
var _curve_points := PackedVector3Array()
var _curve_length := 0.0

func _ready() -> void:
	set_process(false)

func is_dragging() -> bool:
	return is_processing()

func get_unit(i: int) -> RadarSignature:
	return _units[i]

func get_target(i: int) -> Target:
	return _targets[i]

func set_action(new_action: Action) -> void:
	action = new_action
	action_changed.emit(action)
	Input.set_custom_mouse_cursor(MOUSE_CURSORS[action], Input.CURSOR_ARROW, MOUSE_CURSOR_CENTER)

func set_formation(new_formation: Formation) -> void:
	# This prevents bad integer casts from causing errors
	formation = maxi(new_formation, Formation.LINE) as Formation
	formation_changed.emit(formation)

func count_locked_units() -> int:
	return _units.filter(_is_unit_locked).size()

func _is_unit_locked(unit: RadarSignature) -> bool:
	return unit.is_alive() and unit.as_unit().movement_locked

func _command_unit(num_failed: int, i: int, f: Callable) -> int:
	var unit := _units[i]
	var target := _targets[i]
	return num_failed + int(f.call(unit, target) == false) if unit.is_alive() else num_failed

func command_units(f: Callable) -> int:
	assert(_units.size() == _targets.size() )
	#
	return range(_units.size() ).reduce(_command_unit.bind(f), 0)

func command_units_to_stop() -> void:
	return command_units(func (unit: RadarSignature, __: Target) -> void: unit.as_unit().clear_waypoints() )

func command_units_to_move() -> int:
	return command_units(func (unit: RadarSignature, target: Target) -> bool: return unit.as_unit().queue_waypoint(target) )

func command_units_to_target() -> int:
	return command_units(func (unit: RadarSignature, target: Target) -> bool: return unit.as_unit().set_target(target) )

func set_units_selected(selected: bool) -> void:
	command_units(func (unit: RadarSignature, __: Target) -> void: unit.as_unit().selected = selected)

func set_units_movement_lock(lock: bool) -> void:
	command_units(func (unit: RadarSignature, __: Target) -> void: unit.as_unit().movement_locked = lock)

func toggle_units_movement_lock(threshold := 0.5) -> void:
	assert(0.0 <= threshold and threshold <= 1.0)
	#
	set_units_movement_lock(count_locked_units() <= threshold * _units.size() )

func select_units(selection: Array) -> void:
	if null in selection:
		selection = []
	set_units_selected(false)
	_units.assign(selection)
	_targets.resize(_units.size() )
	set_units_selected(true)

func begin_dragging() -> void:
	if _units.is_empty():
		return
	mouse_selection.disable()
	begin_curve(mouse_selection.get_mouse_position_3d() )
	set_process(true)

func stop_dragging() -> void:
	set_process(false)
	end_curve()
	mouse_selection.enable()

func begin_curve(start: Vector3) -> void:
	_curve_length = 0.0
	_curve_points.resize(int(formation) )
	_curve_points.fill(start)
	multimesh_instance.multimesh.instance_count = _targets.size()
	multimesh_instance.multimesh.visible_instance_count = -1
	#
	for i in _targets.size():
		_create_target(i, start)
	assert(start.is_finite() )

func _create_target(i: int, at: Vector3) -> void:
	_targets[i] = Target.new(at)
	multimesh_instance.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, at) )

func _move_target(i: int, to: Vector3) -> void:
	_targets[i].global_position = to
	multimesh_instance.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, to) )

func _interpolate_curve(index: float) -> Vector3:
	var i := int(floor(clampf(index, 0.0, _curve_points.size() - 2) ) )
	var start := _curve_points[i]
	var end := _curve_points[i + 1]
	return start.lerp(end, minf(index - i, 1.0) )

func move_curve(new_endpoint: Vector3) -> void:
	var old_length := _curve_length
	_curve_length += _curve_points[-1].distance_to(new_endpoint)
	_curve_points[-1] = new_endpoint
	if _curve_length <= UNSTABLE_CURVE_LENGTH:
		return
	var length_ratio := _curve_length / old_length
	var targets_step := (_curve_points.size() - 1) / (_targets.size() - 1 + NO_DIVIDE_ZERO)
	# Slide each point along the curve and try to keep them equidistant
	for i in range(1, _curve_points.size() - 1):
		_curve_points[i] = _interpolate_curve(i * length_ratio)
	for i in _targets.size():
		_move_target(i, _interpolate_curve(i * targets_step) )
	assert(new_endpoint.is_finite() )

func end_curve() -> void:
	_calculate_center_units()
	_calculate_center_targets()
	_sort_axis = _center_targets - _center_units
	multimesh_instance.multimesh.visible_instance_count = 0
	# Sort to get a decent low-intersection solution
	_units.sort_custom(_axis_sorter_units)
	_targets.sort_custom(_axis_sorter_targets)
	# Iteratively improve the solution
	cleanup_path_intersections()

func _calculate_center_units() -> void:
	_center_units = _units.reduce(func(sum: Vector3, radar: RadarSignature) -> Vector3:
		return sum + radar.get_future_global_position(), Vector3.ZERO) / maxi(_units.size(), 1)
	assert(_center_units.is_finite() )

func _calculate_center_targets() -> void:
	_center_targets = _targets.reduce(func(sum: Vector3, target: Target) -> Vector3:
		return sum + target.global_position, Vector3.ZERO) / maxi(_targets.size(), 1)
	assert(_center_targets.is_finite() )

## NOTE: When different paths share endpoints, this will always take MAX_CLEANUP_ITERATIONS
func cleanup_path_intersections() -> int:
	var iterations := 0
	#
	while iterations < MAX_CLEANUP_ITERATIONS and _try_to_swap():
		iterations += 1
	return iterations

func _try_to_swap() -> bool:
	var swapped := false
	#
	for i in _targets.size() - 1:
		swapped = swapped or _swap_path_endpoints(i, i + 1)
	return swapped

func _swap_path_endpoints(i: int, j: int) -> bool:
	if not _do_paths_intersect(i, j):
		return false
	var temp := _targets[i]
	_targets[i] = _targets[j]
	_targets[j] = temp
	return true

func _project(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

func _do_paths_intersect(i: int, j: int) -> bool:
	var from_i := _project(_units[i].get_future_global_position() )
	var from_j := _project(_units[j].get_future_global_position() )
	var to_i := _project(_targets[i].global_position)
	var to_j := _project(_targets[j].global_position)
	return Geometry2D.segment_intersects_segment(from_i, to_i, from_j, to_j) != null

func get_nearest_unit(point: Vector3) -> RadarSignature:
	var unit := mouse_selection.get_nearest_node(point, Globals.Layer.UNITS, MAX_SELECTION_DISTANCE)
	return unit.get_radar_signature() if unit is Unit else null

func snap_targets() -> void:
	for i in _targets.size():
		_targets[i] = get_nearest_unit(_targets[i].global_position)
	print("(UnitFormation) %d targets found" % (_targets.size() - _targets.count(null) ) )

func _snap_target_to_nearest_unit(i: int) -> void:
	_targets[i] = get_nearest_unit(_targets[i].position)

func _axis_sorter_units(a: RadarSignature, b: RadarSignature) -> bool:
	var a_offset := a.get_future_global_position() - _center_units
	var b_offset := b.get_future_global_position() - _center_units
	return a_offset.cross(_sort_axis) < b_offset.cross(_sort_axis)

func _axis_sorter_targets(a: Target, b: Target) -> bool:
	var a_offset := a.global_position - _center_targets
	var b_offset := b.global_position - _center_targets
	return a_offset.cross(_sort_axis) < b_offset.cross(_sort_axis)

func _end_move() -> void:
	if action != Action.MOVE:
		return
	command_units_to_stop()
	stop_dragging()
	command_units_to_move()
	action = Action.NONE

func _end_queue_move() -> void:
	if action != Action.QUEUE_MOVE:
		return
	stop_dragging()
	command_units_to_move()
	action = Action.NONE

func _end_target() -> void:
	if action != Action.TARGET:
		return
	stop_dragging()
	command_units_to_target()
	action = Action.NONE

func _end_snap_target() -> void:
	if action != Action.SNAP_TARGET:
		return
	stop_dragging()
	snap_targets()
	command_units_to_target()
	action = Action.NONE

func _on_mouse_selection_selected(bodies: Array[Node3D], _center: Vector3, _span: Vector2) -> void:
	select_units(bodies.map(Unit.to_radar_signature) )

func _process(_dt: float) -> void:
	move_curve(mouse_selection.get_mouse_position_3d() )

func _handle_new_formation_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"line formation"):
		formation = Formation.LINE
	elif event.is_action_pressed(&"v formation"):
		formation = Formation.V
	elif event.is_action_pressed(&"smooth formation"):
		formation = Formation.SMOOTH
	elif event.is_action_pressed(&"precise formation"):
		formation = Formation.PRECISE

func _handle_new_action_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"move"):
		action = Action.MOVE
	elif event.is_action_pressed(&"queue move"):
		action = Action.QUEUE_MOVE
	elif event.is_action_pressed(&"target"):
		action = Action.TARGET
	elif event.is_action_pressed(&"snap target"):
		action = Action.SNAP_TARGET
	if action != Action.NONE:
		begin_dragging()

func _handle_end_action_input(event: InputEvent) -> void:
	if event.is_action_released(&"move"):
		_end_move()
	elif event.is_action_released(&"queue move"):
		_end_queue_move()
	elif event.is_action_released(&"target"):
		_end_target()
	elif event.is_action_released(&"snap target"):
		_end_snap_target()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		return
	if event.is_action_pressed(&"lock units"):
		toggle_units_movement_lock()
	if event.is_action_released(&"stop"):
		command_units_to_stop()
	if action == Action.NONE:
		_handle_new_action_input(event)
	if action != Action.NONE:
		_handle_end_action_input(event)
	_handle_new_formation_input(event)
