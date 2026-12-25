class_name HouseNumbers
extends Node3D
## The number of every house of yours (Districts.number_of), painted flat on its roof in gold
## with a brown edge; in the colour of what is free on a house that is theirs and asked you in,
## once you have furnished it. It lies the way the roof does, and of its four sides on the one that is
## read from where the camera is.

const S: DistrictSettings = preload("res://data/districts.tres")
const FONT: Font = preload("res://assets/fonts/CourierPrime-Bold.woff2")
const PIXELS := 96          # the font's size in the texture, whatever the number's in metres
const CAPITAL := 0.6       # how much of that a digit is high
const LIFT := 0.25          # over the gold leaf
const QUARTER := PI / 2.0
const KEEPS := 0.12         # so far past the corner, in radians, it stays as it lies

@export var districts: Districts
@export var decrees: Decrees
@export var camera: Camera3D

var _labels: Dictionary[int, Label3D] = {}   # building index -> its number
var _side: Dictionary[int, int] = {}         # and on which side of the roof it is read, 0..3
var _lit := -1                               # the house whose number stands out
var _yaw := INF                              # the camera's, when they were turned last


func _ready() -> void:
	districts.building_changed.connect(func(index: int, _yours: bool) -> void: _look_at(index))
	for change: Signal in [districts.house_numbered, districts.building_joined, districts.building_lost]:
		change.connect(_look_at)
	decrees.roof_moved.connect(_on_roof_moved)
	districts.house_moved.connect(func(index: int) -> void:
		if _labels.has(index):
			_lay(index)
			_face(index, false))


func _process(_delta: float) -> void:
	var yaw := camera.global_rotation.y
	if absf(angle_difference(yaw, _yaw)) < 0.02:
		return
	_yaw = yaw
	for index in _labels:
		_face(index, true)


func _look_at(index: int) -> void:
	var has := districts.number_of(index) > 0 and districts.plans(index)
	if has and not _labels.has(index):
		_labels[index] = _paint(districts.number_of(index))
		_face(index, false)
	elif not has and _labels.has(index):
		_labels[index].queue_free()
		_labels.erase(index)
		_side.erase(index)
	if has:
		_color(index)
		_lay(index)


## The number of house `index` stands out for as long as an inspector on his way there is under the
## hand; -1: none.
func light(index: int) -> void:
	if index == _lit:
		return
	var before := _lit
	_lit = index
	for changed: int in [before, index]:
		if _labels.has(changed):
			_color(changed)
			_lay(changed)


func _color(index: int) -> void:
	var yours := districts.wears_yours(index)
	_labels[index].modulate = S.number_lit if index == _lit else S.number_color if yours else S.number_free
	_labels[index].outline_modulate = S.number_lit_edge if index == _lit \
			else S.number_edge_color if yours else S.number_free_edge


## Leave the number of house `index` out while something else lies on its roof.
func cover(index: int, on: bool) -> void:
	if _labels.has(index):
		_labels[index].visible = not on


## A number that rides up with its roof while new floors push it.
func _on_roof_moved(building: Node3D, drop: float) -> void:
	var index := districts.index_of(building)
	if _labels.has(index):
		_lay(index, drop)


func _paint(number: int) -> Label3D:
	var label := Label3D.new()
	label.text = str(number)
	label.font = FONT
	label.font_size = PIXELS
	label.outline_size = roundi(PIXELS * S.number_edge)
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.shaded = false
	label.double_sided = false
	add_child(label)
	return label


## Put the number of house `index` on its roof, `drop` metres under where that will be.
func _lay(index: int, drop := 0.0) -> void:
	var building := districts.buildings[index]
	var size := BuildingBox.size_of(building)
	var label := _labels[index]
	label.global_position = building.global_position \
			+ Vector3.UP * (size.y / 2.0 + DistrictView.ROOF_LIFT + LIFT - drop)
	var wide := FONT.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, PIXELS).x
	var room := minf(size.x, size.z) - S.roof_edge * 2.0
	label.pixel_size = minf(room * S.number_share / (PIXELS * CAPITAL), room * 0.9 / wide) \
			* (S.number_lit_size if index == _lit else 1.0)


## Turn the number of house `index` to the side of its roof that the camera is on.
func _face(index: int, slowly: bool) -> void:
	var base := districts.buildings[index].global_rotation.y
	var off := wrapf(_yaw if _yaw < INF else camera.global_rotation.y, base, base + TAU) - base
	if _side.has(index) and absf(angle_difference(off, _side[index] * QUARTER)) < QUARTER / 2.0 + KEEPS:
		return
	var side := roundi(off / QUARTER) % 4
	var label := _labels[index]
	var from: float = base + _side.get(index, side) * QUARTER
	_side[index] = side
	var to := base + side * QUARTER
	if not slowly:
		_turn(to, label)
		return
	label.create_tween().tween_method(_turn.bind(label), from, from + angle_difference(from, to), S.number_turn) \
			.set_trans(Tween.TRANS_SINE)


## Flat on the roof, its top away from who looks along `yaw`.
func _turn(yaw: float, label: Label3D) -> void:
	if is_instance_valid(label):
		label.global_basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI / 2.0)
