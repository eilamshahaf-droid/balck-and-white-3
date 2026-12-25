class_name HandTools
extends Node
## The god's tags, on top of the hand's movement (god_hand.gd). Click a building, or hold the left
## button still over it for a moment, and what can be done there opens beside the hand; a click on
## one of yours opens its rooms
## (BuildingMenus); at the office building the Fixer stands at, his cards (FixerCards).
## Sliding to one and letting go picks it; let go beside them and they stay, for a click to
## pick one. A click elsewhere, Esc or moving the camera closes them. The one chosen stays a
## moment, and no click goes through it to the house behind.

const Sfx = preload("res://scripts/sfx.gd")
const UI: UiSettings = preload("res://data/ui.tres")

## The hand chose something that can't be had at `building`, and why.
signal refused(building: Node3D, why: String)
## The hand held `building`, which wants nothing: `line` says why.
signal told(building: Node3D, line: String)
## The tags opened.
signal opened

enum Mode { NONE, BUILDING, FIXER }

const RESTS := 6.0   # pixels a hand at rest still moves

@export var menus: BuildingMenus
@export var knocks: Knocks
@export var districts: Districts
@export var breaches: Breaches
## The Fixer's cards, in place of the tags at the key building he is at.
@export var cards: FixerCards
## What City Hall holds: a click on such a card is one on its office.
@export var held: HeldCards
@export var plot_papers: PlotPapers
## What the neighbours want (WishCards): a click opens their petition.
@export var wish_cards: WishCards
@export var petition: Petition
## What can be done about City Hall's appeal: every click on that building or its clerk opens it.
@export var answers: AppealAnswers
## Its two ways to win a block are buttons.
@export var mission: MissionCard
## What becomes of a block whose last name waits.
@export var last_name: LastName
## The man in the cellar's hatch (CellarMan) opens the cellar.
@export var editor: RoomEditor

@onready var hand: GodHand = get_node("../GodHand")

var _wheel: ActionTags
var _mode := Mode.NONE
var _target := {}              # the raycast hit the tags were opened on
var _hung_at := Vector2.ZERO   # where its building was on screen then
var _outline := StandardMaterial3D.new()
var _renew_in := 0.0   # seconds until the tags say what is so by then
var _used := Rect2()    # the card of the Fixer's that was just chosen
var _used_until := 0    # and until when it takes the clicks (ms)
var _eaten := false     # the button went down on something just chosen
var _rest := Timer.new()
var _rests_at := Vector2.INF   # where the hand lies still, and for how long
var _rested := 0.0


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10  # above the HUD and the art style's screen pass
	add_child(layer)
	_wheel = ActionTags.new()
	layer.add_child(_wheel)
	hand.building_clicked.connect(_on_building_clicked)
	hand.own_building_clicked.connect(func(b: Node3D) -> void:
		if not _answers_appeal(b):
			menus.choose(&"rooms", b))
	menus.last_requested.connect(last_name.open_for)
	menus.pen_requested.connect(petition.turn_pen)
	districts.block_changed.connect(_on_block_changed)
	hand.tapped.connect(func(body: Node3D) -> void:
		if body is Clerk:
			answers.open()
		elif body is Citizen and (body as Citizen).resident.rank == Resident.Rank.AGENT:
			show_tags(mission.fixer_place()))
	mission.way_asked.connect(show_tags)
	answers.rep_wanted.connect(wish_cards.help.open_rep_center)
	mission.show_asked.connect(func(building: Node3D) -> void: hand.rig.show_place(building.global_position, false, building))

	_outline.albedo_color = Color(1.0, 0.9, 0.5)
	_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_outline.cull_mode = BaseMaterial3D.CULL_FRONT
	_outline.grow = true
	_outline.grow_amount = 0.3

	hand.long_pressed.connect(_on_long_pressed)
	hand.paper_clicked.connect(_on_paper_clicked)
	cards.gone.connect(_close)
	set_process(false)
	_rest.wait_time = UI.refresh
	_rest.autostart = true
	_rest.timeout.connect(_look_if_resting)
	add_child(_rest)


## The camera moved on: the tags no longer hang beside their building.
func _process(delta: float) -> void:
	if not is_instance_valid(_target.get("collider")) or _place_of(_target.collider).distance_to(_hung_at) > UI.tag_camera_px:
		_close()
		return
	_renew_in -= delta
	if _renew_in <= 0.0:
		_renew_in = UI.refresh
		var items := menus.items(BuildingBox.building_of(_target.collider))
		if items.is_empty():
			_close()   # there is nothing left to do here
			return
		if _mode == Mode.BUILDING:
			_wheel.renew(items)
		else:
			cards.renew(_neighbours_of(items))


## What is open about a house of `block` is out of date: it was won, or lost.
func _on_block_changed(block: int, _state: Districts.State) -> void:
	if _mode != Mode.NONE and is_instance_valid(_target.get("collider")) \
			and districts.block_of(districts.index_of(BuildingBox.building_of(_target.collider))) == block:
		_close()


## A hand that rests on a house of a closed block that can be won, where only homes and the Fixer do anything, is told so, once.
func _look_if_resting() -> void:
	var at := get_viewport().get_mouse_position()
	var house := hand.pointed_part
	var index := districts.index_of(house) if house and hand.held == null and hand.carried == null and _mode == Mode.NONE else -1
	if index < 0 or at.distance_to(_rests_at) > RESTS or districts.state_of(districts.block_of(index)) != Districts.State.CLOSED \
			or districts.first_before(districts.block_of(index)) >= 0 or menus.breaches.has_fixer(house) or menus.campaigns.crew_at(index) > 0 or petition.frame.open.is_hushed():
		_rests_at = at
		_rested = 0.0
		return
	_rested += _rest.wait_time
	if _rested >= UI.hurry_after:
		_rest.stop()
		refused.emit(house, UI.hurry_no)


## The window lost focus with the tags open: the button-up will never come.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _mode != Mode.NONE:
		_close()


## The tags own the mouse buttons while the hand is on them, so nothing under them sees the
## click that picks one.
func _input(event: InputEvent) -> void:
	if _mode == Mode.NONE:
		_eat(event as InputEventMouseButton)
		return
	if event.is_action_pressed(&"ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		_on_button(event as InputEventMouseButton)


## The key that finds the way back.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_1:
		hand.rig.go_home()


## A second click on what was just chosen does nothing.
func _eat(click: InputEventMouseButton) -> void:
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		_eaten = _wheel.is_on_kept(click.position) \
				or Time.get_ticks_msec() < _used_until and _used.has_point(click.position)
	if _eaten:
		get_viewport().set_input_as_handled()
		_eaten = click.pressed


func _on_button(click: InputEventMouseButton) -> void:
	if click.button_index == MOUSE_BUTTON_RIGHT and click.pressed:
		_close()   # never mind
		get_viewport().set_input_as_handled()
	if click.button_index != MOUSE_BUTTON_LEFT:
		return
	# Where the button went, not where the mouse is a frame later.
	var on_one := _point_at(click.position)
	if click.pressed and not on_one:
		_close()   # and the city gets the click
		return
	get_viewport().set_input_as_handled()
	if click.pressed:
		return
	if not on_one:
		_stay()
	elif _mode == Mode.FIXER:
		_choose_card()
	else:
		_choose()


## They stay open until a click.
func _stay() -> void:
	_wheel.stay()
	Pointer.ask(self, true)   # the glove stays where it is, so something must show the mouse


## Holding opens the tags, unless none of them could be chosen and the hand hurries that house
## just by being there: then TakeoverBars says that it need not be pressed.
func _on_long_pressed(hit: Dictionary, at: Vector2) -> void:
	if petition.frame.outline.is_on_button(at):
		return   # he holds its door
	var building := BuildingBox.building_of(hit.collider)
	if building and menus.campaigns.is_at_work(districts.index_of(building)) and menus.items(building).all(
			func(tag: Dictionary) -> bool: return not tag.get("enabled", true)):
		return
	_open(hit, at)


## A click opens what holding the button does, and it stays; where there is only one thing to do it is done.
func _on_building_clicked(hit: Dictionary, at: Vector2) -> void:
	var building := BuildingBox.building_of(hit.collider)
	if _answers_appeal(building) or _knock_at(building):
		return
	var only := menus.only_one(building) if building else &""
	if only != &"":
		var done := menus.choose(only, building)
		Sfx.ui(get_tree(), &"choose" if done else &"error")
		if done:
			petition.tooltip.say_next(building)
		return
	_open(hit, at)
	if _mode != Mode.NONE:
		_stay()


## A click on `building`: is it one in the block City Hall appeals for? Then that is what it is
## about, but for the houses there that you plan.
func _answers_appeal(building: Node3D) -> bool:
	if building == null or not cards.cases.frame.is_quiet(building) or districts.plans(districts.index_of(building)) \
			and districts.index_of(building) != districts.appealed:
		return false
	answers.open()
	return true


## Go to `building` and open its tags.
func show_tags(building: Node3D) -> void:
	if building == null:
		return
	hand.rig.show_place(building.global_position, false, building)
	while hand.rig.is_flying():
		await get_tree().process_frame
	_on_building_clicked({"collider": building}, _place_of(building))


## A click on the house that joins next is a knock, the first one; the second opens its tags.
func _knock_at(building: Node3D) -> bool:
	return building != null and knocks.knock(districts.index_of(building))


## Are tags or cards open.
func is_open() -> bool:
	return _mode != Mode.NONE


func put_away() -> void:
	_close()


## Is there a tag or a card at `at`.
func _point_at(at: Vector2) -> bool:
	if _mode == Mode.FIXER:
		cards.point_at(at)
		return cards.is_on_one()
	_wheel.point_at(at)
	return _wheel.highlighted >= 0


func _open(hit: Dictionary, at: Vector2) -> void:
	var building := BuildingBox.building_of(hit.collider)
	if building == null:
		return
	var items := menus.items(building)
	if items.is_empty():
		if districts.state_of(districts.block_of(districts.index_of(building))) in [Districts.State.FREE, Districts.State.LEFT]:
			told.emit(building, UI.free_line)
		return
	_target = hit
	_hung_at = _place_of(building)
	opened.emit()
	hand.start_pointing(at)
	_set_outline(building, true)
	if breaches.has_fixer(building):
		_mode = Mode.FIXER
		cards.open(building, _neighbours_of(items))
	else:
		_mode = Mode.BUILDING
		_wheel.open(at, items)
	set_process(true)


## Those of `items` that are about the neighbours, while the homes pull at them.
func _neighbours_of(items: Array[Dictionary]) -> Array[Dictionary]:
	return items.filter(func(tag: Dictionary) -> bool: return tag.id in [&"form", &"last"] or tag.id == &"win" and items.size() > 1)


## A click on a paper: a sign over a house of yours opens its rooms, the Fixer's card his orders,
## and anything else is shown where it is.
func _on_paper_clicked(what: Node3D) -> void:
	if what is Sight:
		(what as Sight).look(hand.rig)
	elif what is Inspector and not what is Clerk:
		hand.rig.show_place(what.global_position, false)   # his head from high up, or at the edge
	elif mission.said.taken().has_point(hand.get_viewport().get_mouse_position()):
		menus.choose(&"rooms", what)
	elif petition.frame.outline.is_on_button(hand.get_viewport().get_mouse_position()):
		if _knock_at(what):   # at an office being there is all it takes
			hand.rap()
	elif petition.frame.bars.asking_at(hand.get_viewport().get_mouse_position()):
		if menus.pull.waits_last(districts.block_of(districts.index_of(what))):
			last_name.open_for(districts.block_of(districts.index_of(what)))
		else:
			_send_rep_to(what)
	elif what is PlotLawn:
		plot_papers.press(what)
	elif what is CellarMan:
		editor.open_cellar()
	elif cards.cases.is_asking_at(hand.get_viewport().get_mouse_position()):
		show_tags(what)   # the Fixer there has nothing to do
	elif EdgeLabel.is_out(hand.rig.get_viewport().get_camera_3d(), what.global_position):
		hand.rig.show_place(what.global_position, false, BuildingBox.building_of(what))
	elif petition.tooltip.is_at(hand.get_viewport().get_mouse_position()):
		_on_house_paper(what)
	elif wish_cards.block_at(hand.get_viewport().get_mouse_position()) >= 0:
		petition.open_for(wish_cards.block_at(hand.get_viewport().get_mouse_position()))
	elif _answers_appeal(what):
		return
	elif districts.plans(districts.index_of(what)):
		menus.choose(&"rooms", what)
	elif held.is_on_card(what) and districts.first_before(districts.block_of(districts.index_of(what))) >= 0:
		_show_house(districts.buildings[districts.first_before(districts.block_of(districts.index_of(what)))])
	elif breaches.has_fixer(what) and cards.cases.takes_orders(what) \
			or held.is_on_card(what):
		_on_building_clicked({"collider": what}, hand.get_viewport().get_mouse_position())
	else:
		hand.rig.show_place(what.global_position, false, BuildingBox.building_of(what))


## A Rep goes to the door of `building`; with none free the room that trains them is in the hand.
func _send_rep_to(building: Node3D) -> void:
	if menus.campaigns.has_free_rep():
		Sfx.ui(get_tree(), &"choose" if menus.campaigns.send_all(districts.index_of(building)) else &"error")
	else:
		wish_cards.help.open_rep_center()


## The tag beside `building` was clicked: that is a click on the house.
func _on_house_paper(building: Node3D) -> void:
	if petition.tooltip.leads_to():
		_show_house(petition.tooltip.leads_to())
	elif petition.tooltip.is_on_windows(hand.get_viewport().get_mouse_position()):
		menus.choose(&"sills", building)
	elif districts.plans(districts.index_of(building)):
		hand.own_building_clicked.emit(building)
	else:
		_on_building_clicked({"collider": building}, hand.get_viewport().get_mouse_position())


func _show_house(building: Node3D) -> void:
	hand.rig.show_place(building.global_position, false, building)


## Is what is open now, over another building than `building`, on the screen over `r`.
func covers(r: Rect2, building: Node3D) -> bool:
	if _mode == Mode.NONE or not is_instance_valid(_target.get("collider")) \
			or BuildingBox.building_of(_target.collider) == building:
		return false
	return cards.covers(r) if _mode == Mode.FIXER else _wheel.covers(r)


func _choose_card() -> void:
	if cards.press_bury():
		return   # the orders under it can be had again
	var action := cards.picked()
	var tag := cards.picked_tag()
	var building := BuildingBox.building_of(_target.collider)
	var why: String = breaches.why_not_act(building, action) if tag.is_empty() else tag.note
	_used = cards.card_under_hand()
	_used_until = Time.get_ticks_msec() + roundi(UI.tag_used_seconds * 1000.0)
	_close()
	var done := breaches.act(building, action) if tag.is_empty() else menus.choose(tag.id, building)
	Sfx.ui(get_tree(), &"choose" if done else &"error")
	if not done:
		refused.emit(building, why)


func _choose() -> void:
	var why := _wheel.refusal()
	var wanted := _wheel.wanted()
	var id: StringName = _wheel.close()
	var building: Node3D = BuildingBox.building_of(_target.collider) if is_instance_valid(_target.collider) else null
	_close()
	if why != "" and building and menus.soon(wanted, building) <= UI.early_seconds:
		_wait_for(wanted, building, why)
	elif why != "":
		Sfx.ui(get_tree(), &"error")
		refused.emit(building, why)
	elif id != &"" and building:
		_carry_out(id, building)


func _carry_out(id: StringName, building: Node3D) -> bool:
	var done := menus.choose(id, building)
	Sfx.ui(get_tree(), &"choose" if done else &"error")
	if done and id not in [&"rooms", &"sills"]:   # those have a screen of their own
		_wheel.keep(true)
	return done


## The money for tag `id` is a moment away: it shakes until then.
func _wait_for(id: StringName, building: Node3D, why: String) -> void:
	_wheel.keep(false)
	while menus.soon(id, building) > 0.0:
		await get_tree().process_frame
		if _mode != Mode.NONE:   # something else is open by now
			return
		if not _wheel.is_kept():
			Sfx.ui(get_tree(), &"error")
			refused.emit(building, why)
			return
	_carry_out(id, building)


func _close() -> void:
	if _mode == Mode.NONE:
		return
	_wheel.visible = false
	_wheel.set_process(false)
	if _mode == Mode.FIXER:
		cards.close()
	if is_instance_valid(_target.get("collider")):
		_set_outline(BuildingBox.building_of(_target.collider), false)
	_target = {}
	_mode = Mode.NONE
	set_process(false)
	Pointer.ask(self, false)
	hand.stop_pointing()


## Where building `what` is on screen.
func _place_of(what: Node3D) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	return Vector2.INF if camera.is_position_behind(what.global_position) else camera.unproject_position(what.global_position)


func _set_outline(building: Node3D, on: bool) -> void:
	for mesh in building.find_children("*", "MeshInstance3D", false, false):
		mesh.material_overlay = _outline if on else null
