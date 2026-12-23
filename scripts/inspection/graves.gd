class_name Graves
extends Node3D
## A small grave beside the headquarters for every file that was buried, "Here lies form
## 27-B". When there is place for no more the oldest get a flower instead. Only a sight.

const I: InspectorSettings = preload("res://data/inspectors.tres")
const FONT: Font = preload("res://assets/fonts/SpecialElite-Regular.woff2")
const WIDE := 0.72       # of a stone, for its height
const THICK := 0.2
const FONT_PIXELS := 40

@export var inspectors: Inspectors
@export var districts: Districts

var _count := 0
var _places: Array[Transform3D] = []


func _ready() -> void:
	inspectors.files_counted.connect(_on_files_counted)


## Where the last one is.
func newest() -> Vector3:
	return _places[(_count - 1) % _places.size()].origin


func _on_files_counted(n: int) -> void:
	if _places.is_empty():
		_find_places()
	for k in range(_count, n):
		if k < I.grave_most:
			_raise(k)
		elif k < I.grave_most * 2:
			_plant(k - I.grave_most)
	_count = n


## Two rows along the wall of the headquarters that has the most room before it; they face
## away from it.
func _find_places() -> void:
	var home := districts.start_building()
	var half := BuildingBox.size_of(home) / 2.0
	var best := -1.0
	var out := Vector3.BACK
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var middle := home.to_global(side * (half + Vector3.ONE * (I.grave_from_wall + I.grave_gap / 2.0)))
		var room := _room_at(middle)
		if room > best:
			best = room
			out = side
	var wall := out.abs().dot(half)
	var along := out.cross(Vector3.UP)
	@warning_ignore("integer_division")
	var in_row := I.grave_most / 2
	for k in I.grave_most:
		@warning_ignore("integer_division")
		var row := k / in_row
		var at := out * (wall + I.grave_from_wall + (1 - row) * I.grave_gap) \
				+ along * (k % in_row - (in_row - 1) / 2.0) * I.grave_gap
		var foot := home.to_global(at)
		foot.y = 0.0
		_places.append(Transform3D(Basis.looking_at(home.global_basis * -out), foot))


## Metres from `at` to the nearest street or other building.
func _room_at(at: Vector3) -> float:
	var room := INF
	for road in districts.city.plan.roads:
		for k in road.points.size() - 1:
			var p := Vector2(at.x, at.z)
			var near := Geometry2D.get_closest_point_to_segment(p, road.points[k], road.points[k + 1])
			room = minf(room, p.distance_to(near) - road.width / 2.0)
	for building in districts.buildings:
		if not districts.is_base(building):
			var local := building.to_local(at)
			var half := BuildingBox.size_of(building) / 2.0
			room = minf(room, Vector2(absf(local.x) - half.x, absf(local.z) - half.z).length()
					if absf(local.x) > half.x or absf(local.z) > half.z else -1.0)
	return room


func _raise(k: int) -> void:
	var grave := Node3D.new()
	add_child(grave)
	grave.global_transform = _places[k]
	var high := I.grave_height
	var wide := high * WIDE
	_add(grave, SharedMeshes.unit_sphere(10, 5), I.grave_earth, Vector3(0.0, 0.0, 0.35),
			Vector3(wide * 0.8, high * 0.2, wide * 0.7))
	var slab := SharedMeshes.box(Vector3(wide, high - wide / 2.0, high * THICK))
	_add(grave, slab, I.grave_stone, Vector3.UP * slab.size.y / 2.0)
	var round_top := _add(grave, SharedMeshes.cylinder(wide / 2.0, wide / 2.0, high * THICK), I.grave_stone, Vector3.UP * slab.size.y)
	round_top.rotation.x = PI / 2.0
	var words := Label3D.new()
	words.text = I.grave_words % I.grave_forms[k % I.grave_forms.size()]
	words.font = FONT
	words.font_size = FONT_PIXELS
	words.outline_size = 0
	words.modulate = I.grave_ink
	words.shaded = false
	words.double_sided = false
	words.pixel_size = wide * 0.86 / FONT.get_string_size(I.grave_words.get_slice("\n", 0),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_PIXELS).x
	words.position = Vector3(0.0, high * 0.6, high * THICK / 2.0 + 0.02)
	grave.add_child(words)
	grave.scale = Vector3(1.0, 0.05, 1.0)
	create_tween().tween_property(grave, ^"scale", Vector3.ONE, I.grave_rises) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## A flower on grave `k`.
func _plant(k: int) -> void:
	var grave := get_child(k) as Node3D
	var side := I.grave_height * WIDE * 0.6
	_add(grave, SharedMeshes.unit_sphere(10, 5), Color("4d8a3a"), Vector3(side, 0.7, 0.6), Vector3(0.07, 0.7, 0.07))
	_add(grave, SharedMeshes.unit_sphere(10, 5), I.grave_flower, Vector3(side, 1.4, 0.6), Vector3.ONE * 0.35)


func _add(to: Node3D, mesh: Mesh, color: Color, at: Vector3, stretch := Vector3.ONE) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	part.mesh = mesh
	part.material_override = paint
	part.position = at
	part.scale = stretch
	to.add_child(part)
	return part
