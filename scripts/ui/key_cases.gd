class_name KeyCases
extends Control
## City Hall's pink paper of a key building the Fixer is at. It is a pin on the roof, with him on it and how far
## open the office is; while it is the one open paper (OpenPaper) it is a card beside the house: its
## name, the bar (and while the neighbours sign as well how far they are), what he is doing and, while one of his orders is under the hand (FixerCards), what that would
## add. The hand on either is the hand on the building; while he waits, a click opens his orders (HandTools).
## One he has left has a pin with the bar alone where nothing is held; one that is open has TakeoverBars'
## strip. An office out of sight where he or a Rep is has its pin at the edge it lies beyond.

const S: UiSettings = preload("res://data/ui.tres")

@export var breaches: Breaches
@export var campaigns: Campaigns
@export var pull: Pull
@export var districts: Districts
@export var hand: GodHand
@export var camera: Camera3D
@export var marks: WorldMarks
@export var frame: DeskFrame

## What the hand points at on the Fixer's cards, or null.
var foreseen: FixerAction:
	set(value):
		foreseen = value
		queue_redraw()
## His cards are open beside the building.
var in_use: Node3D

var _told: Array[Node3D] = []   # key buildings with something to say
var _edges: Dictionary[Node3D, Rect2] = {}   # those out of sight, and their pins
var _bars: Dictionary[Node3D, Rect2] = {}   # where the bar of each was drawn
var _timer := 0.0
var _seen := Transform3D()
var _quiet_job := true   # he said nothing at the last job he started
var _joked: Dictionary[FixerAction, bool] = {}   # the jobs whose own joke was heard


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


## Is one of its pins at the edge of the screen.
func has_edges() -> bool:
	return not _edges.is_empty()


## The office where the Fixer waits for the player's orders, in sight; or null.
func waiting() -> Node3D:
	for building in _told:
		if takes_orders(building):
			return building
	return null


## A pin for every closed office out of sight where the Fixer or a Rep is, one under another where they
## lie on the same side.
func _lay_edges() -> void:
	_edges.clear()
	for index in districts.keys:
		var building := districts.buildings[index]
		var fixer := _told.has(building) and breaches.has_fixer(building)
		if building == in_use or is_in_sight(building) or not fixer and campaigns.crew_at(index) == 0 \
				or districts.is_yours(index):
			continue
		var r := EdgeLabel.place(camera, frame, S.pin_asks if _is_waiting(building) else S.pin + Vector2(S.edge_arrow * 3.0, 0.0),
				building.global_position)
		for other: Rect2 in _edges.values():
			if other.grow(S.frame_gap).intersects(r):
				r.position.y = other.end.y + S.frame_gap
		_edges[building] = r


## Is `at` on the sign at the edge of a Fixer who has nothing to do.
func is_asking_at(at: Vector2) -> bool:
	return _edges.keys().any(func(building: Node3D) -> bool:
		return is_instance_valid(building) and _is_waiting(building) and _edges[building].has_point(at))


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


## The room the card of `building` takes on screen, or its pin (FixerCards keeps clear of it).
func card_of(building: Node3D) -> Rect2:
	if _edges.has(building):
		return _edges[building]
	if not _is_card(building):
		var roof := camera.unproject_position(_top_of(building))
		return frame.posts.at(building, RoofPosts.Rank.KEY, frame.open.pin(roof), roof)
	return frame.open.place(building, Vector2(S.case_width, S.case_height + (S.case_order_height if _asks_for_orders(building) else 0.0)
			+ (S.case_race if _is_race(building) else 0.0)
			+ (S.case_let_in_height if breaches.let_in(building) > 0.0 else 0.0)))


func _top_of(building: Node3D) -> Vector3:
	return building.global_position + Vector3.UP * BuildingBox.size_of(building).y / 2.0


## Has it the card, not the pin.
func _is_card(building: Node3D) -> bool:
	return building == in_use or breaches.has_fixer(building) and frame.open.is_at(building)


## Do the neighbours sign there as well.
func _is_race(building: Node3D) -> bool:
	return pull.targets.has(districts.block_of(districts.index_of(building)))


## Does its card have the button for his orders.
func _asks_for_orders(building: Node3D) -> bool:
	return _is_waiting(building) and in_use != building


## The building whose card is at `at`, or null.
func _building_at(at: Vector2) -> Node3D:
	for building in _edges:
		if is_instance_valid(building) and _edges[building].has_point(at):
			return building
	for building in _told:
		if breaches.has_fixer(building) and is_in_sight(building) and card_of(building).has_point(at):
			return building
	return null


func _on_action_started(building: Node3D, action: FixerAction) -> void:
	_quiet_job = not _quiet_job
	if _quiet_job:
		return
	var line := action.joke
	if _joked.has(action):
		line = Voice.one_of(Array(action.more) + Array(breaches.settings.jokes))
	_joked[action] = true
	Voice.say(breaches.fixer_at(building).body, line, Voice.When.NOW)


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
	frame.posts.begin(RoofPosts.Rank.KEY)
	for building in _told:
		if not is_in_sight(building) or _is_card(building):
			continue
		if frame.is_high and breaches.has_fixer(building) and not breaches.is_at(building):   # his own head is on the way there: one of him
			continue
		if breaches.has_fixer(building) or not frame.held.rect_of(districts.index_of(building)).has_area():
			_draw_pin(building)
	for building in _told:   # over the pins
		if _is_card(building):
			_draw_card(building)
	for building in _edges:
		if is_instance_valid(building):
			_draw_edge(building, _edges[building])


## Who is there on City Hall's pink, and how far open the office is.
func _draw_pin(building: Node3D) -> void:
	var r := card_of(building)
	if frame.is_covered(r, building) or frame.is_on_paper(r) or EdgeLabel.is_out(camera, _top_of(building)):
		return
	frame.posts.hang(building, RoofPosts.Rank.KEY, r)
	Ink.stick(self, r, frame.posts.foot_of(building, RoofPosts.Rank.KEY, camera.unproject_position(_top_of(building))))
	_draw_face(building, r)


func _draw_face(building: Node3D, r: Rect2) -> void:
	var index := districts.index_of(building)
	var fixer := breaches.has_fixer(building)
	var hot := r.has_point(get_local_mouse_position())
	if hot:
		draw_rect(r.grow(4.0), S.yellow)
	r = Ink.button(self, r, S.yellow if _is_waiting(building) else S.pink, hot)
	var icon := UiIcon.Kind.FIXER if fixer else (UiIcon.Kind.REP if campaigns.crew_at(index) > 0 else UiIcon.Kind.KEY)
	var room := Rect2(r.position, S.pin - Vector2(0.0, S.pin_foot)).grow(-4.0)
	UiIcon.draw_on(self, icon, room)
	var foot := Rect2(r.position.x + 4.0, r.end.y - S.pin_foot - 1.0, S.pin.x - 8.0, S.pin_foot - 3.0)
	if fixer or campaigns.crew_at(index) == 0:
		_draw_bar(building, foot, _done(building))
	else:
		Ink.bar(self, foot, campaigns.progress_of(index), 0.0, S.blue)
	draw_rect(r, S.ink, false, 2.0)


## How far open `building` is, with what he has done of what he is at.
func _done(building: Node3D) -> float:
	var doing := breaches.doing_at(building)
	var done := breaches.bar_of(building)
	return lerpf(done, minf(done + breaches.progress(doing), 1.0), breaches.action_progress(building)) if doing else done


## The same at the edge of the screen, with an arrow to the office.
func _draw_edge(building: Node3D, r: Rect2) -> void:
	_draw_face(building, r)
	if _is_waiting(building):
		var x := r.position.x + S.pin.x + 6.0
		_write(Vector2(x, r.position.y + 22.0), breaches.settings.asks_words, &"Label", 18)
		_write(Vector2(x, r.position.y + 44.0), districts.key_name(districts.index_of(building)), &"Number", 16)
	EdgeLabel.draw_arrow(self, camera, Vector2(r.end.x - S.edge_arrow * 1.7, r.get_center().y), building.global_position, S.ink)


## A yellow button over `r`.
func _draw_button(r: Rect2, word: String) -> void:
	r = Ink.button(self, r, S.yellow, r.has_point(get_local_mouse_position()))
	var wide := get_theme_font(&"font", &"Label").get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18).x
	_write(Vector2(r.get_center().x - wide / 2.0, r.get_center().y + 6.0), word, &"Label", 18)


## The Fixer stands at the door of `building` with nothing to do.
func _is_waiting(building: Node3D) -> bool:
	return breaches.is_at(building) and breaches.doing_at(building) == null


## Does a click on the card of `building` open the Fixer's cards: he waits there, in sight.
func takes_orders(building: Node3D) -> bool:
	return is_in_sight(building) and _is_waiting(building)


func _draw_card(building: Node3D) -> void:
	var f := breaches.settings
	var r := card_of(building)
	var fast := breaches.doing_at(building) != null and hand.pointed_part == building
	if fast:
		draw_rect(r.grow(3.0), S.yellow)
	Ink.paper(self, r, S.pink)
	frame.open.draw_tip(self, r, building, S.pink)
	var x := r.position.x + 18.0
	var wide := r.size.x - 36.0
	_write(Vector2(x, r.position.y + 24.0), S.case_race_header if _is_race(building) else f.case_header, &"FormHeader", 16)
	_write(Vector2(x, r.position.y + 53.0), districts.key_name(districts.index_of(building)), &"Heading", 25)
	var bar := _done(building)
	var line := ""
	var would := 0.0
	var doing := breaches.doing_at(building)
	if foreseen and in_use == building:
		would = minf(bar + breaches.progress(foreseen), 1.0)
		line = f.case_foreseen % roundi(f.seconds(foreseen))
	elif doing:
		# The bar moves on while he works; what is not yet done stays hatched.
		would = minf(breaches.bar_of(building) + breaches.progress(doing), 1.0)
		line = f.case_doing % [doing.title, ceili(breaches.seconds_left(building))]
		if fast:
			line += " · " + S.strip_fast
	elif not breaches.is_at(building):
		line = f.case_coming
	if _is_race(building):
		r.position.y += S.case_race
		_draw_neighbours(building, Vector2(x, r.position.y))
	_draw_bar(building, Rect2(x, r.position.y + 63.0, wide, 16.0), bar, would)
	if breaches.let_in(building) > 0.0:
		r.position.y += S.case_let_in_height
		_write(Vector2(x, r.position.y + 77.0), S.case_let_in % roundi(breaches.let_in(building) * 100.0), &"Label", 17)
	_write(Vector2(x, r.position.y + 101.0), line, &"Label", 17)
	if _asks_for_orders(building):
		_draw_button(Rect2(x, r.position.y + 91.0, wide, S.case_button), f.case_orders)


## How far the neighbours are, and over the bar under `at` how far he is.
func _draw_neighbours(building: Node3D, at: Vector2) -> void:
	var block := districts.block_of(districts.index_of(building))
	var all := districts.block_members(block).size()
	var signed := districts.joined_in(block)
	_write(at + Vector2(0.0, -10.0), S.case_neighbours_wait if pull.waits_last(block) else S.case_neighbours % (all - signed), &"Label", 17)
	SignedRow.draw(self, at + Vector2(0.0, 22.0), signed, all)
	_write(at + Vector2(0.0, 50.0), S.case_fixer % (breaches.wishes.settings.bar_parts - breaches.parts_full(building)), &"Label", 17)


func _write(at: Vector2, text: String, face: StringName, px: int) -> void:
	draw_string(get_theme_font(&"font", face), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, S.ink)
