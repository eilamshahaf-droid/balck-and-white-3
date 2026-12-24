class_name WayPapers
extends Control
## What is written while a Rep, the Fixer or the man from the cellar hangs from the hand (WayAhead): the yellow
## paper beside the house he walks to when the hand lets go, and on every other office he can work at a scrap
## with what he would do there.

const S: UiSettings = preload("res://data/ui.tres")

@export var way: WayAhead
@export var favour: Favour
@export var districts: Districts
@export var pull: Pull
@export var frame: DeskFrame
@export var marks: WorldMarks
@export var camera: Camera3D

@onready var _head: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _loud: Font = get_theme_font(&"font", &"Number")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	way.changed.connect(_on_changed)
	set_process(false)


func _process(_delta: float) -> void:
	queue_redraw()


## Does it speak about `building` now: then nobody else does.
func hides(building: Node3D) -> bool:
	return building != null and way.to != null and (building == way.to or _has_scrap(building))


func _on_changed() -> void:
	set_process(way.to != null)
	queue_redraw()


## Every house that signs over would be too many.
func _has_scrap(house: Node3D) -> bool:
	return house != way.to and districts.is_office(districts.index_of(house)) and way.among.has(house)


func _draw() -> void:
	if way.to == null:
		return
	var laid: Array[Rect2] = []
	for house in way.among:
		if _has_scrap(house):
			_draw_scrap(house, laid)
	var line := _name(way.to)
	var does := _does(way.to)
	if does != "":
		line += ", " + does
	var wide := maxf(_head.get_string_size(S.way_go, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22).x, _wide(_body, line))
	var r := frame.open.place(way.to, Vector2(wide + 32.0, 68.0))
	frame.open.draw_tip(self, r, way.to, S.yellow)
	Ink.paper(self, r, S.yellow, S.ink)
	draw_string(_head, r.position + Vector2(16.0, 30.0), S.way_go, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 22, S.ink)
	draw_string(_body, r.position + Vector2(16.0, 54.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, S.ink)


## Clear of those `laid` already, higher up on a longer string.
func _draw_scrap(house: Node3D, laid: Array[Rect2]) -> void:
	var top := house.global_position + Vector3.UP * BuildingBox.size_of(house).y / 2.0
	if EdgeLabel.is_out(camera, top):
		return
	var does := _does(house)
	var wide := maxf(_wide(_body, _name(house)), _wide(_loud, does))
	var roof := camera.unproject_position(top)
	var r := frame.open.pin(roof, Vector2(wide + 22.0, 30.0 if does == "" else 52.0))
	for other in laid:
		if other.grow(4.0).intersects(r):
			r.position.y = other.position.y - r.size.y - 5.0
	laid.append(r)
	Ink.stick(self, r, roof)
	Ink.paper(self, r, S.tape_color)
	draw_string(_body, r.position + Vector2(11.0, 21.0), _name(house), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, S.ink)
	draw_string(_loud, r.position + Vector2(11.0, 43.0), does, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, S.ink)


func _wide(font: Font, words: String) -> float:
	return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x


func _name(house: Node3D) -> String:
	return districts.name_of(districts.index_of(house))


## What comes of it when the Fixer works there; a Rep only goes to work.
func _does(house: Node3D) -> String:
	if not way.is_fixer():
		return ""
	var n := 1 if favour.state == Favour.State.CARRIED else pull.would_sign(house)
	return "" if n < 1 else S.way_signs_one if n == 1 else S.way_signs % n
