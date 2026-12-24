class_name KeyCases
extends Control
## City Hall's pink card over a key building the Fixer is at: its name, how far open it
## is, what he is doing and, while one of his cards is under the hand (FixerCards), what
## that would add and its joke. The hand on the card is the hand on the building; while he
## waits, a click on it opens his cards (HandTools). One he has left has a small pink label;
## one that is open has TakeoverBars' strip. While another paper is open his card is folded to
## such a label too (DeskFrame). His bar has a mark at every part that has one more house sign
## (HeardNames has the names). Those out of sight have a card at the right edge,
## under the audit forms, that flies there. One Control draws them all.

const S: UiSettings = preload("res://data/ui.tres")

@export var breaches: Breaches
@export var campaigns: Campaigns
@export var districts: Districts
@export var hand: GodHand
@export var camera: Camera3D
@export var marks: WorldMarks
@export var hud: Hud
@export var forms: AuditForms
@export var frame: DeskFrame
@export var favour: Favour

## What the hand points at on the Fixer's cards, or null.
var foreseen: FixerAction:
	set(value):
		foreseen = value
		queue_redraw()
## His cards are open beside the building.
var in_use: Node3D

var _joking: Dictionary[Node3D, float] = {}   # seconds the joke of a new action still shows
var _told: Array[Node3D] = []   # key buildings with something to say
var _edges: Dictionary[Node3D, Rect2] = {}   # those out of sight, and their cards
var _bars: Dictionary[Node3D, Rect2] = {}   # where the bar of each was drawn
var _timer := 0.0
var _seen := Transform3D()
var _held: Node3D             # the card under the hand stands still
var _held_foot := Vector2.ZERO   # its lower left corner


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.papers.append(_building_at)
	breaches.changed.connect(_look_at)
	frame.turned.connect(queue_redraw)
	breaches.opened.connect(_look_at)
	breaches.action_started.connect(_on_action_started)
	districts.building_changed.connect(func(i: int, _yours: bool) -> void:
		_look_at(districts.buildings[i]))
	districts.block_changed.connect(func(block: int, _state: Districts.State) -> void:
		_look_at(districts.buildings[districts.office_of(block)]))


func _process(delta: float) -> void:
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
		var before := _edges.size()
		_lay_edges()
		if not _told.is_empty() or before + _edges.size() > 0:
			queue_redraw()


## Is `building` where the player can see it.
func is_in_sight(building: Node3D) -> bool:
	var box := marks.bounds_of(building)
	return box.has_area() and get_rect().has_point(box.get_center())


## A card for every closed office out of sight where the Fixer or a Rep is, one under another.
func _lay_edges() -> void:
	var before := _edges.duplicate()
	_edges.clear()
	var y := forms.foot()
	for index in districts.keys:
		var building := districts.buildings[index]
		var fixer := _told.has(building) and breaches.has_fixer(building)
		if building == in_use or is_in_sight(building) or not fixer and campaigns.crew_at(index) == 0 \
				or districts.is_yours(index):
			continue
		var tall := S.edge_height if fixer else S.edge_height_reps
		if building == _held and before.has(building):   # not while the hand is about to click it
			y = before[building].position.y
		_edges[building] = Rect2(size.x - S.dial_margin - S.form_width, y, S.form_width, tall)
		y += tall + S.form_gap


## Where mark `part` on the bar of `building` is, or INF when it isn't on the screen.
func mark_at(building: Node3D, part: int) -> Vector2:
	if not _bars.has(building):
		return Vector2.INF
	var bar := _bars[building]
	return Vector2(bar.position.x + bar.size.x * part / breaches.wishes.settings.bar_parts, bar.end.y)


func _draw_bar(building: Node3D, r: Rect2, done: float, would := 0.0) -> void:
	_bars[building] = r
	Ink.bar(self, r, done, would)
	var parts := breaches.wishes.settings.bar_parts
	for k in range(1, parts):
		var x := r.position.x + r.size.x * k / parts
		draw_line(Vector2(x, r.position.y - S.case_mark), Vector2(x, r.end.y + S.case_mark), S.ink, 2.0)


## The room the card over `building` takes on screen (FixerCards keeps clear of it).
func card_of(building: Node3D) -> Rect2:
	if _edges.has(building):
		return _edges[building]
	if _is_folded(building):
		return _label_rect(building, _small_line(building))
	var box := marks.bounds_of(building)
	var tall := S.case_height + _joke_height(building)
	var at := Vector2(box.get_center().x - S.case_width / 2.0, box.position.y - S.case_gap - tall)
	at.y = maxf(at.y, S.case_top)
	if building == _held and camera.global_transform == _seen:
		return Rect2(_held_foot - Vector2(0.0, tall), Vector2(S.case_width, tall))
	at.x = clampf(at.x, S.case_gap, forms.clear_to(at.y, at.y + tall) - S.case_width - S.case_gap)
	return _clear_of_strip(Rect2(at, Vector2(S.case_width, tall)))


func _is_folded(building: Node3D) -> bool:
	return frame.is_open() and in_use != building


## The building whose card is at `at`, or null.
func _building_at(at: Vector2) -> Node3D:
	for building in _edges:
		if is_instance_valid(building) and _edges[building].has_point(at):
			return building
	for building in _told:
		if breaches.has_fixer(building) and is_in_sight(building) and card_of(building).has_point(at):
			return building
	return null


## `r`, moved to the right of the scraps that hang from the strip where it would lie on them, or under them.
func _clear_of_strip(r: Rect2) -> Rect2:
	var hanging := hud.hanging()
	if not hanging.has_area() or not r.intersects(hanging):
		return r
	r.position.x = hanging.end.x + S.case_gap
	if r.end.x > forms.clear_to(r.position.y, r.end.y) - S.case_gap:
		r.position = Vector2(hanging.end.x - r.size.x, hanging.end.y + S.case_gap)
	return r


## The action whose joke stands under the bar: the one under the hand on his cards, or the one
## he has just begun; or null.
func _joke_of(building: Node3D) -> FixerAction:
	if in_use == building:
		return foreseen
	return breaches.doing_at(building) if _joking.get(building, 0.0) > 0.0 else null


func _joke_height(building: Node3D) -> float:
	var action := _joke_of(building)
	if action == null:
		return 0.0
	return S.case_joke + get_theme_font(&"font", &"Label").get_multiline_string_size("\"%s\"" % action.joke,
			HORIZONTAL_ALIGNMENT_LEFT, S.case_width - 36.0, 17, 3).y


func _on_action_started(building: Node3D, _action: FixerAction) -> void:
	_joking[building] = S.case_joke_seconds


func _look_at(building: Node3D) -> void:
	_told.erase(building)
	if building:
		var i := districts.index_of(building)
		if i >= 0 and districts.is_key(i) and not districts.is_key_open(i) \
				and districts.state_of(districts.block_of(i)) == Districts.State.CLOSED \
				and (breaches.has_fixer(building) or breaches.bar_of(building) > 0.0):
			_told.append(building)
	queue_redraw()


func _draw() -> void:
	_seen = camera.global_transform
	_bars.clear()
	var f := breaches.settings
	for building in _told:
		if is_in_sight(building) and not breaches.has_fixer(building):
			var for_nothing := favour.was_in(districts.block_of(districts.index_of(building)))
			_draw_label(building, f.favour_note if for_nothing else f.left_note)
	# Over the labels, the cards with a Fixer: first the one in use or under the hand; one
	# that would lie on another is only a label.
	var at_work := _told.filter(func(b: Node3D) -> bool: return breaches.has_fixer(b) and (is_in_sight(b) or b == in_use))
	at_work.sort_custom(func(a: Node3D, b: Node3D) -> bool: return _rank(a) > _rank(b))
	var taken: Array[Rect2] = []
	for building: Node3D in at_work:
		var r := card_of(building)
		if _is_folded(building) or taken.any(func(other: Rect2) -> bool: return other.intersects(r)):
			_draw_label(building, _small_line(building))
		else:
			taken.append(r)
			_draw_card(building)
	for building in _edges:
		if is_instance_valid(building):
			_draw_edge(building, _edges[building])


## The card of `building` at the edge of the screen: where, who, how far, and a button when he
## waits for the player.
func _draw_edge(building: Node3D, r: Rect2) -> void:
	var f := breaches.settings
	var title := districts.key_name(districts.index_of(building))
	var x := r.position.x + 16.0
	var wide := r.size.x - 32.0
	if building == _held:
		draw_rect(r.grow(3.0), S.yellow)
	Ink.paper(self, r, S.pink, Color(S.red, 0.5))
	if not breaches.has_fixer(building):   # Reps
		var index := districts.index_of(building)
		_write(Vector2(x, r.position.y + 25.0), f.case_reps % title.to_upper(), &"FormHeader", 16)
		var pin := S.pin_texture.get_size() * (S.strip_pin / S.pin_texture.get_width())
		draw_texture_rect(S.pin_texture, Rect2(Vector2(x, r.position.y + 50.0 - pin.y / 2.0), pin), false)
		var left := ceili(campaigns.seconds_left(index))
		Ink.bar(self, Rect2(x + pin.x + 8.0, r.position.y + 42.0, wide - pin.x - 66.0, 16.0),
				campaigns.progress_of(index), 0.0, S.blue)
		_write(Vector2(r.end.x - 58.0, r.position.y + 56.0), "%d:%02d" % [floori(left / 60.0), left % 60], &"Number", 18)
		return
	_write(Vector2(x, r.position.y + 25.0), title.to_upper(), &"FormHeader", 16)
	_write(Vector2(x, r.position.y + 51.0), _small_line(building), &"Heading", 20)
	var waits := _is_waiting(building)
	var bar := Rect2(x, r.position.y + 68.0, wide - (S.case_button.x + 12.0 if waits else 0.0), 16.0)
	var doing := breaches.doing_at(building)
	var done := breaches.bar_of(building)
	var would := minf(done + f.progress(doing), 1.0) if doing else 0.0
	_draw_bar(building, bar, lerpf(done, would, breaches.action_progress(building)) if doing else done, would)
	if waits:
		_draw_button(Vector2(r.end.x - 16.0, bar.get_center().y), f.case_show)


## A yellow button with its right end at `at`.
func _draw_button(at: Vector2, word: String) -> void:
	var r := Rect2(at - Vector2(S.case_button.x, S.case_button.y / 2.0), S.case_button)
	draw_rect(Rect2(r.position + Vector2(1, 3), r.size), S.paper_shadow)
	draw_rect(r, S.yellow)
	draw_rect(r, S.ink, false, 2.0)
	var wide := get_theme_font(&"font", &"Label").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x
	_write(Vector2(r.get_center().x - wide / 2.0, r.get_center().y + 6.0), word, &"Label", 18)


## The Fixer stands at the door of `building` with nothing to do.
func _is_waiting(building: Node3D) -> bool:
	return breaches.is_at(building) and breaches.doing_at(building) == null


## Does a click on the card of `building` open the Fixer's cards: he waits there, in sight.
func takes_orders(building: Node3D) -> bool:
	return is_in_sight(building) and _is_waiting(building)


func _rank(building: Node3D) -> int:
	return 2 if building == in_use else int(building == hand.pointed_part)


## What the Fixer at `building` is at, in a few words.
func _small_line(building: Node3D) -> String:
	var doing := breaches.doing_at(building)
	if doing:
		return breaches.settings.case_doing % [doing.title, ceili(breaches.seconds_left(building))]
	return breaches.settings.case_waiting if breaches.is_at(building) else breaches.settings.case_coming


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
	var line := ""
	var would := 0.0
	if foreseen and in_use == building:
		would = minf(bar + f.progress(foreseen), 1.0)
		line = f.case_foreseen % roundi(f.seconds(foreseen))
	elif breaches.doing_at(building):
		# The bar moves on while he works; what is not yet done stays hatched.
		would = minf(bar + f.progress(breaches.doing_at(building)), 1.0)
		bar = lerpf(bar, would, breaches.action_progress(building))
		line = f.case_doing % [breaches.doing_at(building).title, ceili(breaches.seconds_left(building))]
		if fast:
			line += " · " + S.strip_fast
	elif not breaches.is_at(building):
		line = f.case_coming
	elif in_use != building:
		line = f.case_here
		_draw_button(Vector2(r.end.x - 18.0, r.position.y + 83.0), f.case_orders)
		wide -= S.case_button.x + 12.0
	_draw_bar(building, Rect2(x, r.position.y + 63.0, wide, 16.0), bar, would)
	_write(Vector2(x, r.position.y + 101.0), line, &"Label", 17)
	var said := _joke_of(building)
	if said == null:
		return
	draw_dashed_line(Vector2(x, r.position.y + 114.0), Vector2(x + wide, r.position.y + 114.0),
			Color(S.red, 0.6), 1.5, 5.0)
	draw_multiline_string(get_theme_font(&"font", &"Label"), Vector2(x, r.position.y + 136.0), "\"%s\"" % said.joke,
			HORIZONTAL_ALIGNMENT_LEFT, wide, 17, 3, S.ink)


## Where the small label of `building` lies that says `line`; empty when there is no room for it.
func _label_rect(building: Node3D, line: String) -> Rect2:
	var top := building.global_position + Vector3.UP * BuildingBox.size_of(building).y / 2.0
	if camera.is_position_behind(top):
		return Rect2()
	var roof := camera.unproject_position(top)
	var title := districts.key_name(districts.index_of(building))
	var wide := maxf(get_theme_font(&"font", &"Heading").get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x,
			get_theme_font(&"font", &"Label").get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17).x) + 24.0
	var r := Rect2(roof - Vector2(wide / 2.0, S.strip_string + 66.0), Vector2(wide, 66.0))
	r.position.y = maxf(r.position.y, S.case_top)   # under the numbers strip
	if r.end.y > roof.y:
		return Rect2()
	r.position.x = minf(r.position.x, forms.clear_to(r.position.y, r.end.y) - wide - S.case_gap)
	return _clear_of_strip(r)


func _draw_label(building: Node3D, line: String) -> void:
	var r := _label_rect(building, line)
	if not r.has_area() or frame.is_covered(r, building):
		return
	var roof := camera.unproject_position(building.global_position + Vector3.UP * BuildingBox.size_of(building).y / 2.0)
	var wide := r.size.x
	var title := districts.key_name(districts.index_of(building))
	Ink.tie(self, Vector2(roof.x, r.end.y), roof)
	Ink.paper(self, r, S.pink, Color(S.red, 0.5))
	_write(r.position + Vector2(12.0, 23.0), title, &"Heading", 18)
	_write(r.position + Vector2(12.0, 43.0), line, &"Label", 17)
	_draw_bar(building, Rect2(r.position + Vector2(12.0, 50.0), Vector2(wide - 24.0, 9.0)), breaches.bar_of(building))


func _write(at: Vector2, text: String, face: StringName, px: int) -> void:
	draw_string(get_theme_font(&"font", face), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, S.ink)
