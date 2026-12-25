class_name LicenceNote
extends Node3D
## City Hall's pink note on the door of the house that came along: "Licence not valid in this district", and
## shutters over its shops. They have their lights on: somebody lives there. When the first block is won the
## shop opens; the shutters go up and the note is laid down as a doormat, where it stays, once the player looks at the
## house: nothing else says it.

const S: AlongSettings = preload("res://data/along.tres")
const OFF := 0.35       # metres from the wall, clear of awnings and sills
const SLATS := 9
const THIN := 0.06

@export var districts: Districts
@export var rooms: Rooms
@export var economy: Economy
@export var party: BlockParty
@export var cases: KeyCases

var _index := -1
var _seen_for := 0.0   # seconds, while they wait to be seen
var _shutters: Array[Node3D] = []
var _note := Node3D.new()
var _slats := StandardMaterial3D.new()
var _dark := StandardMaterial3D.new()


func _ready() -> void:
	set_process(false)
	add_child(_note)
	_slats.albedo_color = S.shutter_color
	_dark.albedo_color = S.shutter_color.darkened(0.25)
	districts.layout_ready.connect(_hang)
	districts.house_moved.connect(func(index: int) -> void:
		if index == _index:
			global_transform = districts.buildings[index].global_transform)
	districts.block_changed.connect(func(_block: int, state: Districts.State) -> void:
		if _index >= 0 and state in [Districts.State.TAKEN, Districts.State.FREE]:
			if FloatingNote.quiet:
				_open(0.0)
			else:
				set_process(true))


func _process(delta: float) -> void:
	var house := districts.buildings[_index]
	var is_seen := economy.in_city and not party.is_on() and cases.is_in_sight(house) \
			and cases.marks.bounds_of(house).size.y >= S.seen_large and house.to_local(cases.camera.global_position).z < 0.0   # its front
	_seen_for = _seen_for + delta if is_seen else 0.0
	if _seen_for >= S.seen_for:
		set_process(false)
		_open(1.0)


func _hang() -> void:
	_index = districts.carried
	if _index < 0:
		return
	var house := districts.buildings[_index]
	global_transform = house.global_transform
	var half := BuildingBox.size_of(house) / 2.0
	var layout := rooms.layout_of(_index)
	var bay := half.x * 2.0 / layout.columns
	var high := half.y * 2.0 / layout.rows
	for piece in layout.pieces:
		if piece.kind.seats() == 0:
			continue
		var front: Array[Vector2i] = piece.cells().filter(func(cell: Vector2i) -> bool: return cell.y == 0)
		for cell in front:   # its front looks along -z: the first column is at our left, which is +x
			_shutters.append(_shutter(Vector3(half.x - (cell.x + 0.5) * bay, high * 0.92 - half.y, -half.z - OFF), Vector2(bay * 0.96, high * 0.84)))
		if not front.is_empty():
			_shutters[-front.size()].add_child(_opens_when(Vector3(-(front.size() - 1) * bay / 2.0, -high * 0.36, -THIN), bay * front.size()))
	var door := Vector3(half.x - (layout.stairs[0] + 0.5) * bay, high * 0.55 - half.y, -half.z - OFF - 0.2)
	_note.position = door
	_note.rotation_degrees.z = 4.0
	var paper := MeshInstance3D.new()
	paper.mesh = SharedMeshes.box(Vector3(S.note_size.x, S.note_size.y, THIN))
	paper.add_to_group(&"no_toon")
	paper.material_override = _plain(S.note_color)
	_note.add_child(paper)
	var words := Label3D.new()
	words.text = S.note
	words.font = preload("res://data/ui_theme.tres").get_font(&"font", &"Label")
	words.font_size = 64
	words.pixel_size = S.note_size.x / 560.0
	words.modulate = Ink.S.ink
	words.line_spacing = -12.0
	words.outline_size = 0
	words.position.z = -THIN
	words.rotation.y = PI
	_note.add_child(words)


## The paper across the shutters of a shop, `wide` metres, with its middle at `middle`: when it opens.
func _opens_when(middle: Vector3, wide: float) -> Node3D:
	var out := Node3D.new()
	out.position = middle
	out.rotation_degrees.z = S.opens_tilt
	var paper := MeshInstance3D.new()
	paper.mesh = SharedMeshes.box(Vector3(wide * 0.98, S.opens_high, THIN))
	paper.material_override = _plain(S.opens_color)
	paper.add_to_group(&"no_toon")
	out.add_child(paper)
	var words := _words("\n".join(HouseNotes.two_rows(Economy.S.shut_words)), S.opens_font, wide * 0.9)
	words.position.z = -THIN
	out.add_child(words)
	return out


func _plain(color: Color) -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.albedo_color = color
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return out


## `text` in letters as large as `wide` metres allow, `most` metres high at most, for whoever looks at the front.
func _words(text: String, most: float, wide: float) -> Label3D:
	var out := Label3D.new()
	out.text = text
	out.font = preload("res://data/ui_theme.tres").get_font(&"font", &"Handwriting")
	out.font_size = 64
	out.pixel_size = minf(most / 64.0, wide / out.font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 64).x)
	out.modulate = Ink.S.ink
	out.outline_size = 0
	out.line_spacing = -20.0
	out.rotation.y = PI
	return out


## A shutter that hangs down from `top`, `wide` and high.
func _shutter(top: Vector3, wide: Vector2) -> Node3D:
	var out := Node3D.new()
	out.position = top
	add_child(out)
	for k in SLATS:
		var slat := MeshInstance3D.new()
		slat.mesh = SharedMeshes.box(Vector3(wide.x, wide.y / SLATS, THIN))
		slat.material_override = _slats if k % 2 == 0 else _dark
		slat.position = Vector3(0.0, -(k + 0.5) * wide.y / SLATS, 0.0)
		out.add_child(slat)
	return out


## The licence is good: the shutters go up, the note goes down before the door.
func _open(pace: float) -> void:
	if _shutters.is_empty() and _note.rotation.x != 0.0:
		return
	var half := BuildingBox.size_of(districts.buildings[_index]) / 2.0
	var opens := create_tween().set_parallel()
	for shutter in _shutters:
		opens.tween_property(shutter, ^"scale:y", 0.02, S.shutters_rise * pace).set_trans(Tween.TRANS_CUBIC)
		opens.tween_callback(shutter.queue_free).set_delay(S.shutters_rise * pace)
	_shutters.clear()
	opens.tween_property(_note, ^"position", Vector3(_note.position.x, THIN - half.y, -half.z - S.note_size.y * 0.7), S.note_falls * pace) \
			.set_delay(S.shutters_rise * pace)
	opens.tween_property(_note, ^"rotation", Vector3(PI / 2.0, 0.0, 0.0), S.note_falls * pace).set_delay(S.shutters_rise * pace)
