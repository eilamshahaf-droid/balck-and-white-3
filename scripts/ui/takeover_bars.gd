class_name TakeoverBars
extends Control
## One line of tape over every building that is changing hands but the one that needs the hand
## (JoinOutline), tied to its roof: the next one signing over in an open block, an office the Fixer opened,
## the next one to come over in the block the homes pull at. It says how long that still takes or what it
## waits for, after a push pin for every Rep at the door; under the god's hand, where that counts, it is yellow. Where two would
## overlap they hang over each other, the one nearer to its end on top; a mere count goes. "Send a Rep" is a button that does it, and "The last name" one that
## asks for the player's word (LastName). While nobody is joining
## a line at the office of the block being won counts who has and says what the pull lacks; the office of the
## closed block under the hand says its name, not where a card says what they want (WishCards). In the
## block City Hall appeals for (Appeals) there are none, and none lies over the building it wants.

const S: UiSettings = preload("res://data/ui.tres")

## One building's strip.
class Strip:
	var building: Node3D
	var share := 0.0
	var pins := 0
	var coming_pins := 0   # Reps on their way
	var line := ""
	var asks := false     # it is a button
	var by_hand := false   # the hand over it would hurry it
	var can_knock := false   # and a click would, once
	var fast := false
	var coming := false   # it comes over by itself: a free block
	var count_only := false   # just the scrap, no bar
	var roof := Vector2.ZERO
	var left := INF       # seconds, while it counts them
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
@export var knocks: Knocks

## The one that signs over or joins next, or that is under the hand while it does; null for none.
## JoinOutline shows it in place of a strip.
var needed: Strip

var _strips: Array[Strip] = []
var _papers: Array[Rect2] = []   # where they are drawn now
var _asks: Dictionary[Node3D, Rect2] = {}   # and those of them that are buttons
var _timer := 0.0
var _seen := Transform3D()
var _pressed := 0.0   # seconds the button has been held on a house it hurries
var _rest_left := S.strip_rest_seconds   # that the word about not pressing still shows


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.papers.append(asking_at)
	hand.shields.append(func(at: Vector2) -> bool:
		return asking_at(at) == null and _papers.any(func(r: Rect2) -> bool: return r.has_point(at)))
	districts.building_joined.connect(func(_index: int) -> void: _timer = 0.0)


func _process(delta: float) -> void:
	_timer -= delta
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


## The house whose button is at the screen place `at`.
func asking_at(at: Vector2) -> Node3D:
	for house in _asks:
		if _asks[house].has_point(at) and is_instance_valid(house):
			return house
	return null


## Is a house all but yours, or about to join: something is just about to happen.
func is_nearly_done() -> bool:
	return _strips.any(func(strip: Strip) -> bool: return strip.share > S.quiet_nearly)


## Is there a strip over `building`.
func is_over(building: Node3D) -> bool:
	return _strips.any(func(strip: Strip) -> bool: return strip.building == building)


## Something changed that can't wait for the next look.
func look() -> void:
	_timer = 0.0
	_read()


## Which buildings have a strip and what it says.
func _read() -> void:
	_read_all()
	_strips = _strips.filter(func(strip: Strip) -> bool: return not frame.is_quiet(strip.building))
	var before := needed.building if needed else null
	needed = null
	for strip in _strips:
		if strip.count_only or strip.asks or not _is_on_screen(strip.building):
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
			and not breaches.has_fixer(districts.buildings[districts.office_of(under)]) and not frame.held.is_up(districts.office_of(under)):
		_strips.append(_count_at(districts.office_of(under), districts.key_name(districts.office_of(under))))
	for block in pull.targets:
		_read_pull(block)


## The next house of `block`, which the homes pull at, and the count at its office: of two
## such blocks with the share each has.
func _read_pull(block: int) -> void:
	var next := pull.next_building(block)
	if next < 0:
		return
	var office := districts.office_of(block)
	var says := not wish_cards.speaks_for(block) and not breaches.has_fixer(districts.buildings[office])   # else the card there counts
	var counted: Array = [districts.joined_in(block), districts.block_members(block).size()]
	if pull.is_waiting(block) and says:
		_strips.append(_count_at(office, S.strip_turn % counted))
	elif pull.is_pulling(block):
		var strip := Strip.new()
		strip.building = districts.buildings[next]
		strip.share = pull.progress_of(next)
		strip.coming = true
		if not inspectors.is_watching():
			strip.left = (1.0 - strip.share) * pull.join_seconds(block)
		strip.line = S.strip_joining % ceili(strip.left) + _helped(strip.left) if strip.left < INF else S.strip_watched
		strip.can_knock = knocks.can(next)
		if pull.waits_last(block):
			strip.line = S.strip_last
			strip.asks = true
		_strips.append(strip)
	elif says:
		counted.append(pull.words(block))
		_strips.append(_count_at(office, S.strip_waiting % counted))


## What the School takes off something that lasts `left` seconds more, and the Health Centre where Reps are `taking`
## an office; nothing below a second.
func _helped(left: float, taking := false) -> String:
	var school := roundi(left * (campaigns.plots.haste() - 1.0))
	var health := roundi(left * campaigns.plots.haste() * (campaigns.plots.taking() - 1.0)) if taking else 0
	return (S.strip_school % school if school > 0 else "") + (S.strip_health % health if health > 0 else "")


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
	strip.by_hand = districts.is_key(index) and campaigns.is_at_work(index)
	strip.can_knock = knocks.can(index)
	strip.fast = strip.by_hand and campaigns.is_watched(index)
	if campaigns.is_at_work(index):
		strip.left = campaigns.seconds_left(index)
	strip.line = line % ceili(strip.left) + _helped(strip.left, districts.is_key(index)) if strip.left < INF \
			else S.strip_watched if not districts.is_key(index) and inspectors.is_watching() \
			else S.strip_rep_comes if strip.coming_pins > 0 else S.strip_rep
	strip.asks = strip.line == S.strip_rep
	_strips.append(strip)


func _draw() -> void:
	_seen = camera.global_transform
	_papers.clear()
	_asks.clear()
	frame.posts.begin(RoofPosts.Rank.JOINS)
	var mouse := get_local_mouse_position()
	var shown: Array[Strip] = []
	for strip in _strips:
		if not is_instance_valid(strip.building) or strip == needed or strip.count_only and frame.is_open():
			continue
		var top := strip.building.global_position \
				+ Vector3.UP * BuildingBox.size_of(strip.building).y / 2.0
		if camera.is_position_behind(top):
			continue
		strip.roof = camera.unproject_position(top)
		if not get_rect().has_point(strip.roof):
			continue
		if frame.is_covered(_rect_of(strip), strip.building) or frame.is_on_paper(_rect_of(strip)):
			continue
		strip.near = strip.roof.distance_squared_to(mouse)
		shown.append(strip)
	shown.sort_custom(_hangs_lower)
	var ribboned := appeals.building()
	var keep_off := marks.bounds_of(ribboned) if ribboned else Rect2()
	var draws: Array[Callable] = []
	for strip in shown:
		var r := _rect_of(strip)
		var under := _under(r)
		if under.has_area() and not strip.count_only:
			r.position.y = under.position.y - S.frame_gap / 2.0 - r.size.y
			if _under(r).has_area() or r.position.y < frame.top_over(r) or frame.is_on_paper(r):
				continue
		if under.has_area() and strip.count_only or keep_off.intersects(r):
			continue
		_papers.append(r)
		frame.posts.hang(strip.building, RoofPosts.Rank.JOINS, r)
		var foot := frame.posts.foot_of(strip.building, RoofPosts.Rank.JOINS, strip.roof)
		if strip.asks:
			_asks[strip.building] = r
			draws.append(_draw_asking.bind(strip.line, r, foot, r.has_point(mouse)))
		else:
			draws.append(DeskFrame.draw_fold.bind(self, r, _words(strip), foot, strip.fast))
	draws.reverse()   # the string of the upper one goes behind the lower
	for draw_it in draws:
		draw_it.call()


## The strips that run out last are laid first, the counts after all of them; else the nearer to the hand.
func _hangs_lower(a: Strip, b: Strip) -> bool:
	if a.count_only != b.count_only:
		return b.count_only
	return a.left > b.left if a.left != b.left else a.near < b.near


## The highest of the papers laid so far that `r` would lie on, or none.
func _under(r: Rect2) -> Rect2:
	var highest := Rect2()
	for other in _papers:
		if other.intersects(r) and (not highest.has_area() or other.position.y < highest.position.y):
			highest = other
	return highest


func _draw_asking(line: String, r: Rect2, roof: Vector2, hot: bool) -> void:
	DeskFrame.tie(self, r, roof)
	var face := Ink.button(self, r, S.yellow if hot else S.tape_color, hot)
	IconText.draw(self, face.position + Vector2(8.0, S.fold_height / 2.0 + S.fold_font * 0.36), line,
			get_theme_font(&"font", &"Number"), S.fold_font, S.ink)


func _words(strip: Strip) -> String:
	return "{rep}".repeat(mini(strip.pins + strip.coming_pins, S.strip_most_pins)) + strip.line


func _rect_of(strip: Strip) -> Rect2:
	var alone := frame.open.pin(strip.roof, Vector2(IconText.width(_words(strip), get_theme_font(&"font", &"Number"), S.fold_font) + 16.0,
			S.fold_height))
	return frame.posts.at(strip.building, RoofPosts.Rank.JOINS, alone, strip.roof)
