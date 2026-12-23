class_name HandTools
extends Node
## The god's tags, on top of the hand's movement (god_hand.gd). Hold the left button still
## over a building for a moment and what can be done there opens beside the hand
## (BuildingMenus); at the office building the Fixer stands at, his cards (FixerCards). The
## hand stays in the middle and points where the mouse goes; letting go picks the tag.
## Dragging still moves the city.

const Sfx = preload("res://scripts/sfx.gd")
const UI: UiSettings = preload("res://data/ui.tres")

## The hand chose something that can't be had at `building`, and why.
signal refused(building: Node3D, why: String)
## The hand held `building`, which wants nothing: `line` says why.
signal told(building: Node3D, line: String)
## The tags opened.
signal opened

enum Mode { NONE, BUILDING, FIXER }

@export var menus: BuildingMenus
@export var districts: Districts
@export var breaches: Breaches
## The Fixer's cards, in place of the tags at the key building he is at.
@export var cards: FixerCards

@onready var hand: GodHand = get_node("../GodHand")

var _wheel: ActionTags
var _mode := Mode.NONE
var _let_go := false       # the button that opened the Fixer's cards has come up
var _target := {}          # the raycast hit the wheel was opened on
var _outline := StandardMaterial3D.new()


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10  # above the HUD and the art style's screen pass
	add_child(layer)
	_wheel = ActionTags.new()
	layer.add_child(_wheel)
	hand.own_building_double_clicked.connect(func(b: Node3D) -> void: menus.choose(&"rooms", b))

	_outline.albedo_color = Color(1.0, 0.9, 0.5)
	_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_outline.cull_mode = BaseMaterial3D.CULL_FRONT
	_outline.grow = true
	_outline.grow_amount = 0.3

	hand.long_pressed.connect(_open)
	hand.paper_clicked.connect(_on_paper_clicked)
	cards.gone.connect(_close)


## The window lost focus with a wheel open: its button-up will never come.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _mode != Mode.NONE:
		_close()


## While a wheel is open it owns the mouse buttons, so the hand never sees the
## release that picks a slice.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and _mode != Mode.NONE:
		_close()
		get_viewport().set_input_as_handled()
		return
	if _mode == Mode.NONE or not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and _mode == Mode.FIXER:
		cards.point_at(event.position)
		_choose_card()
		get_viewport().set_input_as_handled()
	elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_wheel.point_at(event.position)  # where the button came up, not where the mouse is a frame later
		_choose()
		get_viewport().set_input_as_handled()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()  # the click that picks a card
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_close()  # never mind
		get_viewport().set_input_as_handled()


func _open(hit: Dictionary, at: Vector2) -> void:
	var building := BuildingBox.building_of(hit.collider)
	if building == null:
		return
	var items := menus.items(building)
	if items.is_empty():
		told.emit(building, UI.free_line)
		return
	_target = hit
	opened.emit()
	hand.start_pointing(at)
	_set_outline(building, true)
	if breaches.has_fixer(building):
		_mode = Mode.FIXER
		_let_go = false
		cards.open(building)
	else:
		_mode = Mode.BUILDING
		_wheel.open(at, items)


## A click on a paper: a sign over a house of yours opens its rooms, the Fixer's card his orders,
## and anything else is shown where it is.
func _on_paper_clicked(what: Node3D) -> void:
	if districts.owns(what):
		menus.choose(&"rooms", what)
	elif breaches.has_fixer(what) and cards.cases.takes_orders(what):
		_open({"collider": what}, hand.get_viewport().get_mouse_position())
		_let_go = true
	else:
		hand.rig.fly_to(what.global_position, false)


## The button came up with the Fixer's cards open. On a card, that is the choice; the
## first time beside them it only ends the hold, so they can also be clicked.
func _choose_card() -> void:
	var action := cards.picked()
	if action == null:
		if _let_go:
			_close()
		_let_go = true
		return
	var building := BuildingBox.building_of(_target.collider)
	var why := breaches.why_not_act(building, action)
	var done := breaches.act(building, action)
	Sfx.ui(get_tree(), &"choose" if done else &"error")
	_close()
	if not done:
		refused.emit(building, why)


func _choose() -> void:
	var why := _wheel.refusal()
	var id: StringName = _wheel.close()
	var building: Node3D = BuildingBox.building_of(_target.collider) if is_instance_valid(_target.collider) else null
	_close()
	if why != "":
		Sfx.ui(get_tree(), &"error")
		refused.emit(building, why)
	elif id != &"" and building:
		Sfx.ui(get_tree(), &"choose" if menus.choose(id, building) else &"error")


func _close() -> void:
	_wheel.visible = false
	_wheel.set_process(false)
	if _mode == Mode.FIXER:
		cards.close()
	if is_instance_valid(_target.get("collider")):
		_set_outline(BuildingBox.building_of(_target.collider), false)
	_target = {}
	_mode = Mode.NONE
	hand.stop_pointing()


func _set_outline(building: Node3D, on: bool) -> void:
	for mesh in building.find_children("*", "MeshInstance3D", false, false):
		mesh.material_overlay = _outline if on else null
