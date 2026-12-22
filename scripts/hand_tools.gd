class_name HandTools
extends Node
## The god's two wheels, on top of the hand's movement (god_hand.gd).
##
## Hold the left button still for a moment: a wheel opens around the hand. On a building
## of yours it is the building wheel (BuildingMenus: rooms, floors, the sellers, and at
## the main Office training and a loan); on anyone else's, "Send a Rep". Anywhere else,
## the miracle wheel. The hand stays in the middle and points where the mouse goes;
## letting go picks the slice, or puts the miracle in the hand (a glowing orb in the
## palm). It fills the hand: nothing can be picked up meanwhile. The next short click (or
## long press), on the ground or a building, casts it there; a right click puts it away.
## Dragging still moves the city. A circle drawn with the right button casts water
## straight away.

const Sfx = preload("res://scripts/sfx.gd")

## The hand chose something that can't be had at `building` (null on the ground), and why.
signal refused(building: Node3D, why: String)
## A wheel of tags opened.
signal opened

enum Mode { NONE, MIRACLES, BUILDING, SECOND }

## Slices of the building wheel that open a second wheel.
const GROUPS: Array[StringName] = [&"shop"]
## The Fixer's actions on the wheel: "fixer_act_0", "fixer_act_1", ...
const FIXER_ACT := "fixer_act_"
const LOUD_TINT := Color(1.0, 0.4, 0.3)

@export var campaigns: Campaigns
@export var menus: BuildingMenus
@export var districts: Districts
@export var breaches: Breaches

@onready var hand: GodHand = get_node("../GodHand")
@onready var miracles: Miracles = get_node("../Miracles")
@onready var faith: Faith = get_node("../Faith")

var _wheel: ActionTags
var _mode := Mode.NONE
var _target := {}          # the raycast hit the wheel was opened on
var _outline := StandardMaterial3D.new()
## The miracle in the hand (&"" for none).
var charged := &""
var _orb: MeshInstance3D
var _orb_mat := StandardMaterial3D.new()
var _glow: OmniLight3D
var _colors := {}   # miracle id -> colour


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

	# The charged miracle: a small glowing orb in the palm.
	_orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sphere := SphereMesh.new()
	sphere.radius = 0.6
	sphere.height = 1.2
	_orb = MeshInstance3D.new()
	_orb.mesh = sphere
	_orb.material_override = _orb_mat
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orb.position = Vector3(0, -0.6, 0.6)
	_orb.visible = false
	hand.add_child(_orb)
	_glow = OmniLight3D.new()
	_glow.omni_range = 8.0
	_glow.light_energy = 2.0
	_orb.add_child(_glow)
	for item in miracles.wheel_items():
		_colors[item.id] = item.color

	hand.long_pressed.connect(_open)
	hand.tool_clicked.connect(_cast_charged)
	hand.right_clicked.connect(func(): _charge(&""))
	hand.circle_drawn.connect(func(at: Vector2, _radius: float): miracles.cast_at_screen(&"water", at))


## The window lost focus with a wheel open: its button-up will never come.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _mode != Mode.NONE:
		_close()


## While a wheel is open it owns the mouse buttons, so the hand never sees the
## release that picks a slice.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and (_mode != Mode.NONE or charged != &""):
		if _mode != Mode.NONE:
			_close()
		else:
			_charge(&"")
		get_viewport().set_input_as_handled()
		return
	if _mode == Mode.NONE or not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_wheel.point_at(event.position)  # where the button came up, not where the mouse is a frame later
		_choose()
		get_viewport().set_input_as_handled()
	elif event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()  # the click that picks from a second wheel
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_close()  # never mind
		get_viewport().set_input_as_handled()


func _open(hit: Dictionary, at: Vector2) -> void:
	if charged != &"":
		_cast_charged(hit)
		return
	_target = hit
	opened.emit()
	hand.start_pointing(at)
	var building := BuildingBox.building_of(hit.collider)
	if building:
		_mode = Mode.BUILDING
		_set_outline(building, true)
		_wheel.open(at, _building_items(building))
	else:
		_mode = Mode.MIRACLES
		var items: Array[Dictionary] = miracles.wheel_items()
		for item in items:
			var wait: float = miracles.ready_in(item.id)
			var price := "%d paperwork" % roundi(item.cost)
			item.note = "ready in %ds" % ceili(wait) if wait > 0.0 else price
			item.enabled = wait <= 0.0 and faith.belief_pool >= item.cost
		_wheel.open(at, items)


func _choose() -> void:
	var why := _wheel.refusal()
	var id: StringName = _wheel.close()
	var building: Node3D = BuildingBox.building_of(_target.collider) if is_instance_valid(_target.collider) else null
	if why != "":
		Sfx.ui(get_tree(), &"error")
	if id != &"":
		match _mode:
			Mode.MIRACLES:
				_charge(id)
			Mode.BUILDING:
				if building and id == &"send":
					campaigns.send(building)
					Sfx.ui(get_tree(), &"choose")
				elif building and id == &"fixer":
					breaches.send(building)
					Sfx.ui(get_tree(), &"choose")
				elif building and String(id).begins_with(FIXER_ACT):
					var actions := breaches.actions_at(building)
					var n := String(id).trim_prefix(FIXER_ACT).to_int()
					var done := n < actions.size() and breaches.act(building, actions[n])
					Sfx.ui(get_tree(), &"choose" if done else &"error")
				elif building and GROUPS.has(id):
					# A second wheel in the same place; the next click picks from it.
					_mode = Mode.SECOND
					_wheel.open(_wheel.center, menus.items(building, id))
					return
				elif building:
					Sfx.ui(get_tree(), &"choose" if menus.choose(id, building) else &"error")
			Mode.SECOND:
				if building:
					Sfx.ui(get_tree(), &"choose" if menus.choose(id, building) else &"error")
	_close()
	if why != "":
		refused.emit(building, why)


func _close() -> void:
	_wheel.visible = false
	_wheel.set_process(false)
	if _mode in [Mode.BUILDING, Mode.SECOND] and is_instance_valid(_target.collider):
		_set_outline(BuildingBox.building_of(_target.collider), false)
	_target = {}
	_mode = Mode.NONE
	hand.stop_pointing()


func _cast_charged(hit: Dictionary) -> void:
	miracles.cast(charged, hit.position)
	_charge(&"")


func _charge(kind: StringName) -> void:
	charged = kind
	hand.carrying_tool = kind != &""
	_orb.visible = kind != &""
	if _orb.visible:
		_orb_mat.albedo_color = _colors[kind]
		_glow.light_color = _colors[kind]
		Sfx.play(get_tree(), hand.global_position, &"chime", 0.4)


## The building wheel of your own building; "Send a Rep" on anyone else's (it reads
## "call back" while Reps are at it).
func _building_items(building: Node3D) -> Array[Dictionary]:
	if districts.owns(building):
		return menus.items(building)
	var why := campaigns.why_not(building)
	var sent := campaigns.is_sent(building)
	var items: Array[Dictionary] = [{"id": &"send", "label": "Send a Rep", "color": Color(0.5, 0.75, 1.0),
			"note": "call back" if sent else ("go" if why == "" else why),
			"enabled": sent or why == ""}]
	var i := districts.index_of(building)
	if i >= 0 and districts.is_key(i) and not districts.is_key_open(i):
		var there := breaches.target == building
		var stuck := breaches.why_not(building)
		var color := breaches.settings.line_color
		items.append({"id": &"fixer", "label": "Call the Fixer back" if there else "Send the Fixer",
				"color": color, "note": "" if there else ("go" if stuck == "" else stuck),
				"enabled": there or stuck == ""})
		if there:
			var actions := breaches.actions_at(building)
			for n in actions.size():
				var why_act := breaches.why_not_act(building, actions[n])
				items.append({"id": StringName(FIXER_ACT + str(n)), "label": actions[n].title,
						"color": color.lerp(LOUD_TINT, 0.5) if actions[n].loud else color,
						"note": why_act if why_act != "" else breaches.price_of(actions[n]),
						"effect": breaches.gain_of(actions[n]),
						"enabled": why_act == ""})
	return items


func _set_outline(building: Node3D, on: bool) -> void:
	for mesh in building.find_children("*", "MeshInstance3D", false, false):
		mesh.material_overlay = _outline if on else null
