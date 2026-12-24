class_name TakeoverBars
extends Control
## A strip of tape over every building that is changing hands but the one that needs the hand (JoinOutline), tied by a string to its own
## roof: the next one signing over in an open block, an office the Fixer opened, the next one
## to come over in the block the homes pull at. It says how far along it is, how long it
## still takes or what it waits for, and has a push pin for every Rep at the door. Under the
## god's hand, where that counts, it is edged in yellow. Where two would overlap the one
## farther from the hand has just its bar. A scrap at the office of the block being won
## counts who has joined for a moment after each, and while nobody is joining says what the pull lacks; the office of
## the closed block under the hand says its name; not where a card says what they want (WishCards). While a paper is open on the desk only how far
## each house is stays, "8%" (DeskFrame). In the block
## City Hall appeals for (Appeals) there are none, and none lies over the building it wants.

const S: UiSettings = preload("res://data/ui.tres")

## One building's strip.
class Strip:
	var building: Node3D
	var share := 0.0
	var pins := 0
	var coming_pins := 0   # Reps on their way
	var line := ""
	var by_hand := false   # the hand over it would hurry it
	var fast := false
	var coming := false   # it comes over by itself: a free block
	var count_only := false   # just the scrap, no bar
	var roof := Vector2.ZERO
	var folded := false   # drawn as the bar alone this time
	var near := 0.0       # how far the hand is from it


@export var districts: Districts
@export var campaigns: Campaigns
@export var pull: Pull
@export var economy: Economy
@export var inspectors: Inspectors
@export var breaches: Breaches
@export var hand: GodHand
@export var camera: Camera3D
@export var frame: DeskFrame
@export var appeals: Appeals
@export var marks: WorldMarks
@export var wish_cards: WishCards

## The one that signs over or joins next, or that is under the hand while it does; null for none.
## JoinOutline shows it in place of a strip.
var needed: Strip

var _strips: Array[Strip] = []
var _news: Dictionary[int, float] = {}   # block -> seconds its count still shows after somebody joined
var _papers: Array[Rect2] = []   # where they are drawn now
var _timer := 0.0
var _seen := Transform3D()
var _pressed := 0.0   # seconds the button has been held on a house it hurries
var _rest_left := S.strip_rest_seconds   # that the word about not pressing still shows


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.shields.append(func(at: Vector2) -> bool:
		return _papers.any(func(r: Rect2) -> bool: return r.has_point(at)))
	districts.building_joined.connect(func(index: int) -> void:
		_news[districts.block_of(index)] = S.strip_news_seconds)


func _process(delta: float) -> void:
	_timer -= delta
	for block in _news:
		_news[block] -= delta
	if _timer <= 0.0:
		_timer = S.refresh
		_read()
		_watch_press()
		queue_redraw()
	elif not _strips.is_empty() and camera.global_transform != _seen:
		queue_redraw()


## Who holds the button down to hurry a house learns, once, that the hand need only be there.
func _watch_press() -> void:
	if _pressed >= S.strip_rest_after:
		_rest_left -= S.refresh
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
			and _strips.any(func(strip: Strip) -> bool: return strip.fast):
		_pressed += S.refresh
	else:
		_pressed = 0.0


## Has the button been held on it for so long that somebody thinks it has to be.
func is_pressed_too_long(strip: Strip) -> bool:
	return strip.fast and _pressed >= S.strip_rest_after and _rest_left > 0.0


## Is a house all but yours, or about to join: something is just about to happen.
func is_nearly_done() -> bool:
	return _strips.any(func(strip: Strip) -> bool: return strip.share > S.quiet_nearly)


## Is there a strip over `building`.
func is_over(building: Node3D) -> bool:
	return _strips.any(func(strip: Strip) -> bool: return strip.building == building)


## Which buildings have a strip and what it says.
func _read() -> void:
	_read_all()
	_strips = _strips.filter(func(strip: Strip) -> bool: return not frame.is_quiet(strip.building))
	var before := needed.building if needed else null
	needed = null
	for strip in _strips:
		if strip.count_only or strip.line == S.strip_rep or not _is_on_screen(strip.building):
			continue
		if strip.building == hand.pointed_part:
			needed = strip
			break
		if needed == null or strip.building == before or needed.building != before and strip.share > needed.share:
			needed = strip


func _is_on_screen(building: Node3D) -> bool:
	return is_instance_valid(building) and not camera.is_position_behind(building.global_position) \
			and get_rect().has_point(camera.unproject_position(building.global_position))


func _read_all() -> void:
	_strips.clear()
	for block in districts.block_count():
		if campaigns.next_in(block) >= 0:
			_add(campaigns.next_in(block), S.strip_signing)
	for index in districts.keys:
		if districts.is_key_open(index) and not districts.is_yours(index) \
				and districts.state_of(districts.block_of(index)) == Districts.State.CLOSED:
			var joined := districts.joined_in(districts.block_of(index))
			_add(index, S.strip_taking + (S.strip_again % joined if joined > 0 else ""))
	var under := _closed_block_under()
	if under >= 0 and not wish_cards.speaks_for(under) and not pull.targets.has(under) and not districts.is_key_open(districts.office_of(under)) \
			and not breaches.has_fixer(districts.buildings[districts.office_of(under)]):
		_strips.append(_count_at(districts.office_of(under), districts.key_name(districts.office_of(under))))
	for block in pull.targets:
		_read_pull(block)


## The next house of `block`, which the homes pull at, and the count at its office: of two
## such blocks with the share each has.
func _read_pull(block: int) -> void:
	var next := pull.next_building(block)
	if next < 0:
		return
	var says := not wish_cards.speaks_for(block)   # else the card there counts
	var office := districts.office_of(block)
	var counted: Array = [districts.joined_in(block), districts.block_members(block).size()]
	if pull.is_waiting(block) and says:
		_strips.append(_count_at(office, S.strip_turn % counted))
	elif pull.is_pulling(block):
		var strip := Strip.new()
		strip.building = districts.buildings[next]
		strip.share = pull.progress_of(next)
		strip.coming = true
		strip.line = S.strip_watched if inspectors.is_watching() \
				else S.strip_joining % ceili((1.0 - strip.share) * pull.join_seconds(block))
		_strips.append(strip)
		if next != office and says and _news.get(block, 0.0) > 0.0:
			_strips.append(_count_at(office, S.strip_joined % counted))
	elif says:
		counted.append(pull.words(block))
		_strips.append(_count_at(office, S.strip_waiting % counted))


## The closed block the hand is over, but for its office, or -1.
func _closed_block_under() -> int:
	var index := districts.index_of(hand.pointed_part) if hand.pointed_part else -1
	if index < 0 or districts.is_office(index):
		return -1
	var block := districts.block_of(index)
	return block if districts.state_of(block) == Districts.State.CLOSED else -1


## Just a scrap over building `index`, no bar.
func _count_at(index: int, line: String) -> Strip:
	var count := Strip.new()
	count.building = districts.buildings[index]
	count.count_only = true
	count.line = line
	return count


## The strip of a building signing over or being taken; `line` says how long it still takes.
func _add(index: int, line: String) -> void:
	var strip := Strip.new()
	strip.building = districts.buildings[index]
	strip.share = campaigns.progress_of(index)
	strip.pins = campaigns.crew_at(index)
	strip.coming_pins = campaigns.crew_sent(index) - strip.pins
	strip.by_hand = campaigns.is_at_work(index)
	strip.fast = strip.by_hand and campaigns.is_watched(index)
	strip.line = line % ceili(campaigns.seconds_left(index)) if campaigns.is_at_work(index) \
			else S.strip_watched if not districts.is_key(index) and inspectors.is_watching() \
			else S.strip_rep_comes if strip.coming_pins > 0 else S.strip_rep
	_strips.append(strip)


func _draw() -> void:
	_seen = camera.global_transform
	_papers.clear()
	var mouse := get_local_mouse_position()
	var shown: Array[Strip] = []
	var fold := frame.is_open()
	for strip in _strips:
		if not is_instance_valid(strip.building) or strip == needed or fold and strip.count_only:
			continue
		var top := strip.building.global_position \
				+ Vector3.UP * BuildingBox.size_of(strip.building).y / 2.0
		if camera.is_position_behind(top):
			continue
		strip.roof = camera.unproject_position(top)
		if not get_rect().has_point(strip.roof):
			continue
		if fold:
			_draw_folded(strip)
			continue
		if frame.is_covered(_whole_rect(strip), strip.building):
			continue
		strip.near = strip.roof.distance_squared_to(mouse)
		shown.append(strip)
	shown.sort_custom(func(a: Strip, b: Strip) -> bool: return a.near < b.near)
	var taken: Array[Rect2] = []
	var ribboned := appeals.building()
	var keep_off := marks.bounds_of(ribboned) if ribboned else Rect2()
	for strip in shown:
		var whole := _whole_rect(strip)
		strip.folded = taken.any(func(r: Rect2) -> bool: return r.intersects(whole)) \
				or keep_off.intersects(whole)
		if not strip.folded:
			taken.append(whole)
	# The nearest last, so it lies on top.
	for k in range(shown.size() - 1, -1, -1):
		if shown[k].folded and not shown[k].count_only:
			_draw_bar_alone(shown[k])
		elif not shown[k].folded:
			_draw_strip(shown[k])


## How far it is, with a magnet when it comes over by itself or a pin when it is taken.
func _draw_folded(strip: Strip) -> void:
	var words := "%s%d%%" % ["{pull}" if strip.coming else ("{rep}" if strip.pins > 0 else ""), floori(strip.share * 100.0)]
	var r := frame.fold(words, strip.roof)
	if not frame.is_covered(r, strip.building):
		_papers.append(r)
		DeskFrame.draw_fold(self, r, words, strip.roof, strip.fast)


func _whole_rect(strip: Strip) -> Rect2:
	if strip.count_only:
		var wide := _scrap_width(strip.line)
		return frame.inside(Rect2(strip.roof - Vector2(wide / 2.0, S.strip_string + S.scrap_height),
				Vector2(wide, S.scrap_height)), strip.roof)
	var r := Rect2(strip.roof - Vector2(S.strip_tape.x / 2.0, S.strip_string + S.strip_tape.y), S.strip_tape)
	if strip.fast or strip.line != "":
		r.size.y += S.scrap_height
		r.position.y -= S.scrap_height
	return frame.inside(r, strip.roof)


func _scrap_width(line: String) -> float:
	return IconText.width(line, get_theme_font(&"font", &"Label"), 16) + 20.0


func _draw_strip(strip: Strip) -> void:
	var whole := _whole_rect(strip)
	_papers.append(whole)
	var tape := Rect2(whole.position, S.strip_tape)
	var middle := whole.get_center().x
	DeskFrame.tie(self, whole, strip.roof)
	if strip.fast:
		draw_rect(tape.grow(3.0), S.yellow)
	if not strip.count_only:
		_draw_tape(tape, strip)
	var line := strip.line
	if line == "":
		return
	var body := get_theme_font(&"font", &"Label")
	var wide := _scrap_width(line)
	var top := whole.position.y if strip.count_only else tape.end.y + 1.0
	var scrap := Rect2(middle - wide / 2.0, top, wide, S.scrap_height)
	draw_rect(Rect2(scrap.position + Vector2(1, 3), scrap.size), S.paper_shadow)
	draw_rect(scrap, S.yellow if strip.fast else S.tape_color)
	IconText.draw(self, scrap.position + Vector2(10.0, 17.0), line, body, 16, S.ink)


func _draw_tape(tape: Rect2, strip: Strip) -> void:
	draw_rect(Rect2(tape.position + Vector2(1, 3), tape.size), S.paper_shadow)
	draw_rect(tape, S.tape_color)
	var font := get_theme_font(&"font", &"Number")
	var middle := tape.get_center().y
	draw_string(font, Vector2(tape.position.x + 10.0, middle + 6.0), "%d%%" % floori(strip.share * 100.0),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, S.ink)
	var right := tape.end.x - 10.0
	var pin := S.pin_texture.get_size() * (S.strip_pin / S.pin_texture.get_width())
	for k in mini(strip.pins + strip.coming_pins, S.strip_most_pins):
		right -= pin.x
		draw_texture_rect(S.pin_texture, Rect2(Vector2(right, middle - pin.y / 2.0), pin), false,
				Color(1.0, 1.0, 1.0, 1.0 if k < strip.pins else S.strip_coming))
		right -= 3.0
	var from := tape.position.x + 58.0
	_draw_bar(Rect2(from, middle - 6.0, right - 6.0 - from, 12.0), strip)


func _draw_bar_alone(strip: Strip) -> void:
	var bar := Rect2(strip.roof - Vector2(S.strip_small.x / 2.0, S.strip_string * 0.5 + S.strip_small.y),
			S.strip_small)
	Ink.tie(self, Vector2(strip.roof.x, bar.end.y), strip.roof)
	draw_rect(bar.grow(3.0), S.tape_color)
	_draw_bar(bar, strip)


func _draw_bar(r: Rect2, strip: Strip) -> void:
	draw_rect(r, S.note_paper.lightened(0.5))
	draw_rect(Rect2(r.position, Vector2(r.size.x * strip.share, r.size.y)),
			S.freedom if strip.coming else S.blue)
	draw_rect(r, S.ink, false, 1.5)
