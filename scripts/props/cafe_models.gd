class_name CafeModels
extends RefCounted
## What a cafe on the pavement is made of, out of the Artist's pieces (StreetModels): a table with its cups, a stool, a
## parasol, the board, and the cup that is its sign. They look to -z.

const TABLES: Array[StringName] = [&"table_reel", &"table_button"]
const STOOLS: Array[StringName] = [&"stool_0", &"stool_1", &"stool_2", &"stool_3"]

static var _paints: Dictionary[Color, StandardMaterial3D] = {}


static func table(n: int) -> Node3D:
	return _of([TABLES[n % TABLES.size()]])


static func stool(n: int) -> Node3D:
	return _of([STOOLS[n % STOOLS.size()]])


static func board() -> Node3D:
	return _of([&"board"])


static func cup() -> Node3D:
	return _of([&"cup"])


## Open; its cloth is the child "Shade", which folds round the pole when it is made narrow.
static func parasol() -> Node3D:
	var out := _of([&"pole", &"shade"])
	out.get_child(1).name = &"Shade"
	return out


static func paint(color: Color) -> StandardMaterial3D:
	if not _paints.has(color):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.8
		_paints[color] = m
	return _paints[color]


static func _of(nodes: Array[StringName]) -> Node3D:
	var out := Node3D.new()
	for node in nodes:
		var part := StreetModels.part(&"cafe", node)
		part.rotation.y = PI
		out.add_child(part)
	return out
