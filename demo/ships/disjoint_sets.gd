class_name DisjointSets extends RefCounted

# See https://en.wikipedia.org/wiki/Disjoint-set_data_structure

var _num_sets := 0
var _parents := PackedInt32Array()
var _sizes := PackedInt32Array()

func count_items() -> int:
	return _parents.size()

func count_sets() -> int:
	return _num_sets

func get_size_of_set(item: int) -> int:
	return _sizes[find_set_representative(item) ]

func find_set_representative(item: int) -> int:
	var parent := _parents[item]
	parent = item if parent == item else find_set_representative(parent)
	_parents[item] = parent
	return parent

func are_in_same_set(item_a: int, item_b: int) -> bool:
	return find_set_representative(item_a) == find_set_representative(item_b)

func reset() -> void:
	for item in _parents.size():
		_parents[item] = item
	_num_sets = _parents.size()
	_sizes.fill(1)

func resize(new_num_sets: int) -> void:
	_num_sets = new_num_sets
	_parents.resize(new_num_sets)
	_sizes.resize(new_num_sets)
	reset()

func create_set() -> int:
	var new_set := _parents.size()
	_num_sets += 1
	_parents.push_back(new_set)
	_sizes.push_back(1)
	return new_set

func _root_union(small_set: int, big_set: int) -> void:
	_parents[small_set] = big_set
	_sizes[big_set] = _sizes[small_set] + _sizes[big_set]
	_num_sets -= 1

## NOTE: Undo or removal is not supported
func union_sets(item_a: int, item_b: int) -> void:
	var a_root := find_set_representative(item_a)
	var b_root := find_set_representative(item_b)
	if a_root == b_root:
		return
	if _sizes[b_root] > _sizes[a_root]:
		_root_union(a_root, b_root)
	else:
		_root_union(b_root, a_root)
	assert(0 <= _num_sets)
