class_name BuildingTooltip
extends IconLabel
## A kraft luggage tag on a short string from the building under the hand, beside it and never on
## it (OpenPaper). It says what the building under the hand is and how it stands, in little
## pictures where it can: on one of yours who lives and works there, what it brings in and
## what it is missing, under a small picture of the house; on a neighbour how to have it next; on a closed block its office and
## the pull, with a picture of what City Hall holds there. What a bar over the roof already shows it leaves out.
## A click on it is one on its building, and its yellow foot says what that opens. Beside that a house of yours has the
## button for its windows, where the district has them (Sills).

## The hand is over another building now; null: none, or something else has the word.
signal pointed(building: Node3D)

const S: DistrictSettings = preload("res://data/districts.tres")
const UI: UiSettings = preload("res://data/ui.tres")

@export var menus: BuildingMenus
@export var districts: Districts
@export var economy: Economy
@export var pull: Pull
@export var camera: Camera3D
@export var hand: GodHand
@export var note: RefusalNote
@export var forms: AuditForms
@export var campaigns: Campaigns
@export var breaches: Breaches
@export var rooms: Rooms
@export var line: SigningLine
@export var held: HeldCards
@export var frame: DeskFrame
@export var scraps: TapeScraps
@export var shrine: Shrine
@export var surprise: Surprise
@export var sills: Sills

var _over: Node3D
var _layout: BuildingLayout   # of the house of yours under the hand
var _held := -1    # the office under the hand that holds something
var _first := -1   # the office of the block to be won before this one
var _timer := 0.0
var _from := Vector2.ZERO   # where its string begins on the screen, from this label's corner
var _foot := ""             # what a click opens
var _next: Node3D           # the player just put that one first: it says so until the hand is elsewhere
var _in_line := false       # it speaks of the neighbours in line, from the glove's cuff


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme_type_variation = &"TagLabel"
	custom_minimum_size.y = UI.cuff_height   # lower than this its eyelet would be squashed
	visible = false
	hand.papers.append(func(at: Vector2) -> Node3D: return _over if is_at(at) else null)


func _process(delta: float) -> void:
	_timer -= delta
	var mouse := get_viewport().get_mouse_position()
	if visible:
		_hang()
	if _timer > 0.0:
		return
	_timer = S.tooltip_interval
	var building := frame.open.building if frame.open.by_hand and not frame.open.is_at_man() and not frame.is_taken() and hand.held == null else null
	if building and (note.visible or scraps.is_at_hand() or breaches.has_fixer(building) or _has_sign(building, mouse) and not is_at(mouse)):
		building = null   # City Hall's pink card or a sign says it all
	_in_line = line.is_under(camera, mouse, UI.cuff_line_reach)
	if _in_line:
		building = null
	if building != _next:
		_next = null
	if building != _over:
		_over = building
		pointed.emit(building)
	if not _in_line and (building == null or _signs_petition(building) or building != _next and frame.bars.needed and frame.bars.needed.building == building):
		visible = false
		return
	_first = -1
	_held = -1
	_foot = ""
	var words := UI.cuff_line if _in_line else _describe(building)
	var i := districts.index_of(building)
	_layout = rooms.layout_of(i) if districts.plans(i) else null
	gap_under_first = UI.house_on_tag.y + 8.0 if _layout else (UI.held_on_tag.y + 8.0 if _held >= 0 else 0.0)
	custom_minimum_size.x = UI.house_on_tag.x + UI.cuff_hole_inset * 2.0 + 24.0 if _layout or _held >= 0 else 0.0
	foot_gap = UI.cuff_foot + 6.0 if _foot != "" else 0.0
	if _foot != "":
		custom_minimum_size.x = maxf(custom_minimum_size.x, IconText.width(_foot, get_theme_font(&"font"), PayButton.TEXT_SIZE) \
				+ get_theme_stylebox(&"normal").get_minimum_size().x + 30.0)
		if building and sills.is_open(i):
			custom_minimum_size.x = maxf(custom_minimum_size.x, UI.cuff_two_wide)
	if text != words:
		text = words
		reset_size()
		queue_redraw()
	visible = true
	_hang()


## Is the button for the windows at `at` on the screen.
func is_on_windows(at: Vector2) -> bool:
	return is_at(at) and _has_windows() and _foot_part(true).has_point(at - position)


func _has_windows() -> bool:
	return _foot != "" and sills.is_open(districts.index_of(_over))


## Where the yellow button is, or that for the windows.
func _foot_part(windows: bool) -> Rect2:
	var paper := get_theme_stylebox(&"normal")
	var all := Rect2(paper.get_margin(SIDE_LEFT), size.y - paper.get_margin(SIDE_BOTTOM) - UI.cuff_foot, size.x - paper.get_minimum_size().x, UI.cuff_foot)
	if not _has_windows():
		return all
	all.size.x = (all.size.x - UI.frame_gap) / 2.0
	if windows:
		all.position.x += all.size.x + UI.frame_gap
	return all


## The office a click on it leads to, that of the block to be won before this one, or null.
func leads_to() -> Node3D:
	return districts.buildings[_first] if _first >= 0 else null


## The player just put `building` first.
func say_next(building: Node3D) -> void:
	_next = building
	_timer = 0.0


## Does it say so of `building`: then nothing else has to say when it joins.
func speaks_of(building: Node3D) -> bool:
	return visible and _next != null and _next == building


## Does it lie at `at` on the screen, for a building.
func is_at(at: Vector2) -> bool:
	return visible and not _in_line and is_instance_valid(_over) and get_rect().has_point(at)


## Is the hand on a sign over `building` that says it all itself, or does the card of its block's wish.
func _has_sign(building: Node3D, mouse: Vector2) -> bool:
	return frame.flags.is_hot(building) or frame.wish_cards.is_over(building) or frame.appeal_label.rect().has_point(mouse)


## The petition says it all about the block being won, and AppealAnswers about the building City
## Hall wants back.
func _signs_petition(building: Node3D) -> bool:
	var index := districts.index_of(building)
	return index == districts.appealed or index >= 0 and pull.targets.has(districts.block_of(index))


func _draw() -> void:
	super()
	var hole := Vector2(size.x - UI.cuff_hole_inset if _flipped() else UI.cuff_hole_inset,
			size.y / 2.0)
	# Drawn here and not in the paper, which stretches with the words.
	draw_circle(hole, UI.cuff_eyelet, UI.kraft_edge.lightened(0.35), true, -1.0, true)
	draw_circle(hole, UI.cuff_eyelet, UI.kraft_edge, false, 1.0, true)
	draw_circle(hole, UI.cuff_eyelet * 0.45, UI.ink, true, -1.0, true)
	draw_line(_from, hole, UI.string_color.darkened(0.15), 2.0, true)
	if _first >= 0:
		_draw_way(districts.buildings[_first])
	var paper := get_theme_stylebox(&"normal")
	if _foot != "":
		var mouse := get_viewport().get_mouse_position()
		PayButton.draw(self, _foot_part(false), _foot, true, is_at(mouse) and not is_on_windows(mouse))
		if _has_windows():
			PayButton.draw(self, _foot_part(true), sills.settings.tag, true, is_on_windows(mouse), UI.tape_color)
			if not sills.is_known:
				_draw_new(_foot_part(true))
	var under := Vector2(paper.get_margin(SIDE_LEFT) + 2.0, paper.get_margin(SIDE_TOP)
			+ get_theme_font(&"font").get_height(get_theme_font_size(&"font_size")) + 6.0)
	if _layout:
		HousePicture.draw(self, Rect2(under, UI.house_on_tag), _layout)
	elif _held >= 0:
		var room := Rect2(under, UI.held_on_tag)
		draw_rect(room, UI.note_paper.lightened(0.5))
		held.draw_held(self, _held, room.grow(-4.0))
		draw_rect(room, UI.ink, false, 1.5)
		if not districts.is_key_open(_held):
			HeldCards.draw_bound(self, room)


## "new" on a scrap over the corner of button `r`.
func _draw_new(r: Rect2) -> void:
	var font := get_theme_font(&"font", &"Number")
	var wide := font.get_string_size(sills.settings.tag_new, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 14.0
	draw_set_transform(Vector2(r.end.x - wide * 0.4, r.position.y - 4.0), deg_to_rad(5.0))
	Ink.paper(self, Rect2(-wide / 2.0, -11.0, wide, 22.0), UI.note_paper)
	draw_string(font, Vector2(-wide / 2.0 + 7.0, 5.0), sills.settings.tag_new, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, UI.ink)
	draw_set_transform(Vector2.ZERO)


## A string from the tag to the office it names, while that is on the screen.
func _draw_way(office: Node3D) -> void:
	var top := office.global_position + Vector3.UP * BuildingBox.size_of(office).y / 2.0
	if camera.is_position_behind(top):
		return
	var roof := camera.unproject_position(top)
	if not get_viewport_rect().has_point(roof) or get_rect().has_point(roof):
		return
	roof -= position
	Ink.tie(self, roof.clamp(Vector2.ZERO, size) if roof.x < 0.0 or roof.x > size.x
			else Vector2(size.x / 2.0, clampf(roof.y, 0.0, size.y)), roof)


## Beside the house, with the eyelet toward it; what it says of a line of neighbours beside the glove's cuff.
func _hang() -> void:
	var at := position
	var from := Vector2.ZERO
	var right := true
	if _in_line:
		from = camera.unproject_position(hand.global_position + Vector3.UP * UI.cuff_lift)
		at.y = from.y + UI.cuff_string.y - size.y / 2.0
		right = from.x + UI.cuff_string.x + size.x < forms.clear_to(at.y, at.y + size.y)
		at.x = from.x + (UI.cuff_string.x if right else -UI.cuff_string.x - size.x)
	elif is_instance_valid(_over):
		at = frame.open.place(_over, size).position
		var box := frame.outline.marks.bounds_of(_over)
		right = at.x + size.x / 2.0 > box.get_center().x
		from = Vector2(at.x if right else at.x + size.x, at.y + size.y / 2.0).clamp(box.position, box.end)
	var variation := &"TagLabel" if right else &"TagLabelFlip"
	if theme_type_variation != variation:
		theme_type_variation = variation
	if _first >= 0 or not at.is_equal_approx(position) or not (from - at).is_equal_approx(_from):
		position = at
		_from = from - at
		queue_redraw()


func _flipped() -> bool:
	return theme_type_variation == &"TagLabelFlip"


func _describe(building: Node3D) -> String:
	var i := districts.index_of(building)
	if i < 0:
		return ""
	var block := districts.block_of(i)
	var lines := PackedStringArray([districts.numbered_name(i)])
	var seal := rooms.seals.of(i)
	if seal:
		lines.append(UI.sealed_line % seal.kind.title)
	if districts.asks(i):   # one line is enough
		_foot = UI.cuff_plan
		var short := economy.lacks.short_room(i)
		var missing := economy.lacks.short_count(i) if short else 0
		lines.append(UI.asks_line if short == null else UI.asks_short % [short.kind.title, missing, "" if missing == 1 else "s"])
		return "\n".join(lines)
	if districts.plans(i):
		_foot = UI.cuff_plan
		lines.append_array(_own_lines(i))
		return "\n".join(lines)
	match districts.state_of(block):
		Districts.State.FREE:
			lines.append(UI.free_line)
		Districts.State.LEFT:
			lines.append(UI.left_line)
		Districts.State.CLOSED:
			lines.append_array(_closed_lines(i, block))
		_:
			if building == _next:
				lines.append_array(_next_lines(i))
			elif not campaigns.is_at_work(i):
				lines.append(UI.cuff_joins % ceili(campaigns.seconds_for(i)))
				_foot = _first_offer(building)
	return "\n".join(lines)


## How long it takes the house `i`, which signs now, and how long after a knock.
func _next_lines(i: int) -> PackedStringArray:
	var left := campaigns.seconds_left(i)
	if left == INF:
		return PackedStringArray([UI.cuff_next])
	var lines := PackedStringArray([UI.cuff_next + " " + UI.cuff_joins % ceili(left)])
	if frame.bars.knocks.can(i):
		lines.append(Knocks.S.tag % ceili(frame.bars.knocks.seconds_after(i)))
	return lines


func _own_lines(i: int) -> PackedStringArray:
	var sum := economy.sum_of(i)
	var lines := PackedStringArray()
	if sum.residents > 0:
		lines.append("{person}%d" % sum.residents)
	var money := sum.money - sum.upkeep
	var paperwork := sum.paperwork - sum.upkeep_paperwork
	var brings := PackedStringArray()
	if not is_zero_approx(money):
		brings.append(PayScrap.brings(money))
	if not is_zero_approx(paperwork):
		brings.append("{paper}%s" % PayScrap.pages_a_second(paperwork))
	if not brings.is_empty():
		lines.append("   ".join(brings))
	if districts.is_gift(i) and shrine.a_minute > 0.0:
		lines.append(Shrine.S.tag_words % roundi(shrine.a_minute))
	var lacks := ""
	for picture in economy.words.missing_pictures(i):
		lacks += "{no_%s}  " % IconText.PICTURES.find_key(picture)
	if lacks != "":
		lines.append(lacks)
	lines.append_array(economy.words.missing_in(i))
	return lines


func _closed_lines(i: int, block: int) -> PackedStringArray:
	var lines := PackedStringArray()
	if districts.is_joined(i):
		lines.append("Came over to you")
	elif districts.is_key(i):
		if surprise.is_used(i):
			lines.append(Surprise.S.used_words)
		lines.append(S.offices_line(Array(districts.keys).filter(districts.sends_inspectors).size()))
		if held.holds(i) and frame.mission.asks_for_block():
			_held = i
			lines.append(S.held_line % held.title_at(i))
		if breaches.bar_of(districts.buildings[i]) > 0.0 and not districts.is_key_open(i):
			var f := breaches.settings
			lines.append((f.favour_note if frame.mission.favour.was_in(block) else f.left_note)
					% roundi(breaches.bar_of(districts.buildings[i]) * 100.0))
	elif held.is_up(districts.office_of(block)):
		var office := districts.office_of(block)
		lines.append(S.held_there % [districts.key_name(office), held.title_at(office)])
	if districts.is_key(i) and districts.is_key_open(i):
		lines.append("Open: Reps can take it")
	elif pull.why_not(block) != "":
		_first = districts.first_before(block)
		if _first >= 0:
			lines.insert(0, sentence(pull.why_not(block)) + ".")
			_foot = S.mission_show
		else:
			lines.append(sentence(pull.why_not(block)))
	else:
		var ahead := pull.price_words(block)
		lines.append("{pull}" + (pull.words(block) if ahead == "" else ahead))
		if frame.mission.asks_for_block():   # not before that step
			_foot = _first_offer(districts.buildings[i])
	return lines


## The first thing to be had among what a click on `building` offers.
func _first_offer(building: Node3D) -> String:
	for tag in menus.items(building):
		if tag.enabled:
			var words := String(tag.label).replace("\n", " ")
			return words if menus.only_one(building) != &"" else UI.cuff_opens % words
	return ""


static func sentence(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)
