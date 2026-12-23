class_name KeyCases
extends Control
## City Hall's pink card over a key building the Fixer is at: its name, how far open it
## is, what he is doing and, while one of his cards is under the hand (FixerCards), what
## that would add and its joke. The hand on the card is the hand on the building. One he has
## left has a small pink label; one that is open has TakeoverBars' strip. One Control draws
## them all.

const S: UiSettings = preload("res://data/ui.tres")

@export var breaches: Breaches
@export var districts: Districts
@export var hand: GodHand
@export var camera: Camera3D
@export var marks: WorldMarks
@export var hud: Hud
@export var forms: AuditForms

## What the hand points at on the Fixer's cards, or null.
var foreseen: FixerAction:
	set(value):
		foreseen = value
		queue_redraw()
## His cards are open beside the building.
var in_use: Node3D

var _joking: Dictionary[Node3D, float] = {}   # seconds the joke of a new action still shows
var _told: Array[Node3D] = []   # key buildings with something to say
var _timer := 0.0
var _seen := Transform3D()
var _held: Node3D             # the card under the hand stands still
var _held_foot := Vector2.ZERO   # its lower left corner


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.papers.append(_building_at)
	breaches.changed.connect(_look_at)
	breaches.opened.connect(_look_at)
	breaches.action_started.connect(_on_action_started)
	districts.building_changed.connect(func(i: int, _yours: bool) -> void:
		_look_at(districts.buildings[i]))


func _process(delta: float) -> void:
	if _told.is_empty():
		return
	for building: Node3D in _joking:
		_joking[building] -= delta
	var under := _building_at(get_local_mouse_position())
	if under != _held:
		if under:
			var r := card_of(under)
			_held_foot = Vector2(r.position.x, r.end.y)
		_held = under
	_timer -= delta
	if _timer <= 0.0 or camera.global_transform != _seen:
		_timer = S.refresh
		queue_redraw()


## The room the card over `building` takes on screen (FixerCards keeps clear of it).
func card_of(building: Node3D) -> Rect2:
	var box := marks.bounds_of(building)
	var tall := S.case_height + (S.case_joke if _is_tall(building) else 0.0)
	var at := Vector2(box.get_center().x - S.case_width / 2.0, box.position.y - S.case_gap - tall)
	at.y = maxf(at.y, S.case_top)
	if building == _held and camera.global_transform == _seen:
		return Rect2(_held_foot - Vector2(0.0, tall), Vector2(S.case_width, tall))
	at.x = clampf(at.x, S.case_gap, forms.clear_to(at.y, at.y + tall) - S.case_width - S.case_gap)
	return _clear_of_pay(Rect2(at, Vector2(S.case_width, tall)))


## The building whose card is at `at`, or null.
func _building_at(at: Vector2) -> Node3D:
	for building in _told:
		if breaches.has_fixer(building) and _on_screen(building) and card_of(building).has_point(at):
			return building
	return null


## `r`, moved to the right of the holiday pay's slip where it would lie on it.
func _clear_of_pay(r: Rect2) -> Rect2:
	var pay := hud.pay_rect()
	if pay.has_area() and r.intersects(pay):
		r.position.x = pay.end.x + S.case_gap
	return r


## Room under the bar for a joke: his cards are open, or he has just begun something.
func _is_tall(building: Node3D) -> bool:
	return in_use == building or breaches.doing_at(building) != null and _joking.get(building, 0.0) > 0.0


func _on_action_started(building: Node3D, _action: FixerAction) -> void:
	_joking[building] = S.case_joke_seconds


func _look_at(building: Node3D) -> void:
	_told.erase(building)
	if building:
		var i := districts.index_of(building)
		if i >= 0 and districts.is_key(i) and not districts.is_yours(i) and not districts.is_key_open(i) \
				and (breaches.has_fixer(building) or breaches.bar_of(building) > 0.0):
			_told.append(building)
	queue_redraw()


func _draw() -> void:
	_seen = camera.global_transform
	var f := breaches.settings
	for building in _told:
		if _on_screen(building) and not breaches.has_fixer(building):
			_draw_label(building, f.left_note % roundi(breaches.bar_of(building) * 100.0))
	# Over the labels, the cards with a Fixer: first the one in use or under the hand; one
	# that would lie on another is only a label.
	var at_work := _told.filter(func(b: Node3D) -> bool: return breaches.has_fixer(b) and _on_screen(b))
	at_work.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _rank(a) > _rank(b))
	var taken: Array[Rect2] = []
	for building: Node3D in at_work:
		var r := card_of(building)
		if taken.any(func(other: Rect2) -> bool: return other.intersects(r)):
			_draw_label(building, _small_line(building))
		else:
			taken.append(r)
			_draw_card(building)


func _rank(building: Node3D) -> int:
	return 2 if building == in_use else int(building == hand.pointed_part)


## How far the Fixer at `building` is, in a few words.
func _small_line(building: Node3D) -> String:
	var doing := breaches.doing_at(building)
	return breaches.settings.case_doing % [doing.title, ceili(breaches.seconds_left(building))] if doing \
			else breaches.settings.left_note % roundi(breaches.bar_of(building) * 100.0)


func _on_screen(building: Node3D) -> bool:
	return is_instance_valid(building) and marks.bounds_of(building).has_area()


func _draw_card(building: Node3D) -> void:
	var f := breaches.settings
	var r := card_of(building)
	var fast := breaches.doing_at(building) != null and hand.pointed_part == building
	if fast:
		draw_rect(r.grow(3.0), S.yellow)
	Ink.paper(self, r, S.pink, Color(S.red, 0.5))
	var x := r.position.x + 18.0
	var wide := r.size.x - 36.0
	_write(Vector2(x, r.position.y + 24.0), f.case_header, &"FormHeader", 16)
	_write(Vector2(x, r.position.y + 53.0), districts.key_name(districts.index_of(building)), &"Heading", 25)
	var bar := breaches.bar_of(building)
	var now := roundi(bar * 100.0)
	var line := f.case_open % now
	var would := 0.0
	if foreseen and in_use == building:
		would = minf(bar + f.progress(foreseen), 1.0)
		line = f.case_foreseen % [now, roundi(would * 100.0), roundi(f.seconds(foreseen))]
	elif breaches.doing_at(building):
		# The bar moves on while he works; what is not yet done stays hatched.
		would = minf(bar + f.progress(breaches.doing_at(building)), 1.0)
		bar = lerpf(bar, would, breaches.action_progress(building))
		line = f.case_doing % [breaches.doing_at(building).title, ceili(breaches.seconds_left(building))]
		if fast:
			line += " · " + S.strip_fast
	elif not breaches.is_at(building):
		line = f.case_coming % now
	elif in_use != building:
		line = f.case_waiting % now
	Ink.bar(self, Rect2(x, r.position.y + 63.0, wide, 16.0), bar, would)
	_write(Vector2(x, r.position.y + 101.0), line, &"Label", 17)
	if not _is_tall(building):
		return
	var low := breaches.lying_low()
	var said := foreseen if in_use == building else breaches.doing_at(building)
	var words := "\"%s\"" % said.joke if said else low
	if words == "":
		return
	draw_dashed_line(Vector2(x, r.position.y + 114.0), Vector2(x + wide, r.position.y + 114.0),
			Color(S.red, 0.6), 1.5, 5.0)
	draw_multiline_string(get_theme_font(&"font", &"Label"), Vector2(x, r.position.y + 136.0), words,
			HORIZONTAL_ALIGNMENT_LEFT, wide, 17, 3, S.ink if said else S.red)


func _draw_label(building: Node3D, line: String) -> void:
	var top := building.global_position + Vector3.UP * BuildingBox.size_of(building).y / 2.0
	if camera.is_position_behind(top):
		return
	var roof := camera.unproject_position(top)
	var title := districts.key_name(districts.index_of(building))
	var wide := maxf(get_theme_font(&"font", &"Heading").get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x,
			get_theme_font(&"font", &"Label").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x) + 24.0
	var r := Rect2(roof - Vector2(wide / 2.0, S.strip_string + 54.0), Vector2(wide, 54.0))
	r.position.y = maxf(r.position.y, S.case_top)   # under the numbers strip
	if r.end.y > roof.y:
		return
	r.position.x = minf(r.position.x, forms.clear_to(r.position.y, r.end.y) - wide - S.case_gap)
	r = _clear_of_pay(r)
	Ink.tie(self, Vector2(roof.x, r.end.y), roof)
	Ink.paper(self, r, S.pink, Color(S.red, 0.5))
	_write(r.position + Vector2(12.0, 23.0), title, &"Heading", 18)
	_write(r.position + Vector2(12.0, 44.0), line, &"Label", 17)


func _write(at: Vector2, text: String, face: StringName, px: int) -> void:
	draw_string(get_theme_font(&"font", face), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, S.ink)
