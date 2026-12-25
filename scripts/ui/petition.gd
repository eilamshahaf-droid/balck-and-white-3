class_name Petition
extends Control
## The petition the block being won signs, beside the building under the hand: a line for
## every building with the pull it asks for, next to a column that shows the pull there is.
## Who has joined has signed; the one joining now writes its name as it goes, with the time it
## still takes; the first line the pull doesn't reach says what is missing and what would
## bring it. Under the next line is the button to sign for them: the glove writes the rest of
## the name, and that house joins at once. It stays while the hand is on its way to it. It gives
## way to whatever the player opens (DeskFrame), and a block that waits its turn has none.
##
## What a block wants (Wishes) lies on it as a white slip, between those who sign anyway and those
## who wait for it, with the button that leads there (WishHelp). A click on the card with that wish
## (WishCards) opens the petition too, also of a block the homes don't pull at yet. Esc puts it away.
## Where houses of the player's own would lie under it on either side it is folded to the line that is signed next,
## until the hand is on it. With papers to spare the button signs ahead for one whom the pull doesn't reach yet: the name
## stands there in pencil until then, and the button says at what pull they join. Once the wish is true its slip is soon only a line. Where the last name waits for the player's word the button
## asks for that (LastName). In the second district the pen may stay in it (Pen): then a dashed box says when it signs, in place of the button.

const Sfx := preload("res://scripts/sfx.gd")
const S: UiSettings = preload("res://data/ui.tres")
const D: DistrictSettings = preload("res://data/districts.tres")
const LINE_SIZE := 16
const PEN_GAP := 8.0   # over the button about the pen

enum Part { NONE, MAIN, WISH, PEN }

@export var tooltip: BuildingTooltip
@export var districts: Districts
@export var pull: Pull
@export var economy: Economy
@export var inspectors: Inspectors
@export var population: Population
@export var rooms: Rooms
@export var forms: AuditForms
@export var marks: WorldMarks
@export var mission: MissionCard
@export var cases: KeyCases
@export var breaches: Breaches
@export var frame: DeskFrame
@export var wishes: Wishes
@export var favour: Favour
@export var help: WishHelp
@export var cards: WishCards
@export var last_name: LastName
@export var pen: Pen

var _building: Node3D   # the one under the hand, or the last that was, in a block being won
var _block := -1         # that block
var _stays := 0.0        # seconds it still waits for the hand
var _pointed := false    # the hand is over the block now
var _opened := false     # with a click on what they want
var _shut := -1          # the block it was put away for, until the hand leaves that
var _hot := Part.NONE  # what is under it
var _on_left := true
var _is_folded := false
var _timer := 0.0
var _next := 0           # the line signed next
var _ends := PackedFloat32Array()   # where every line ends
var _slip_top := 0.0     # where the wish lies
var _form_top := 0.0     # and the button for the next line, or for the block; 0 for none
var _early := EarlyClick.new()
var _told: Dictionary[int, float] = {}   # block -> seconds its wish, come true, was read

@onready var _head: Font = get_theme_font(&"font", &"FormHeader")
@onready var _title: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")
@onready var _pen: Font = get_theme_font(&"font", &"Handwriting")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)
	add_child(_early)
	tooltip.pointed.connect(_on_pointed)


## What the button that signs for `who` says (null: nobody lives there).
static func sign_words(who: Resident, office: bool, words := S.petition_sign) -> String:
	var fallback := S.petition_sign_office if office else S.petition_sign_nobody
	return words % (who.first_name if who and not office else fallback)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		match _button_at((event as InputEventMouseButton).position):
			Part.WISH:
				var done := help.go(_block)
				Sfx.ui(get_tree(), &"choose" if done else &"error")
				if done:
					_show(false)
			Part.PEN:
				turn_pen()
			Part.MAIN when not _is_aimed():
				Sfx.ui(get_tree(), &"choose" if pull.aim(_block) else &"error")
				_timer = 0.0
			Part.MAIN when pull.waits_last(_block):
				Sfx.ui(get_tree(), &"choose")
				last_name.open_for(_block)
			Part.MAIN when pull.can_sign_ahead(_block):
				Sfx.ui(get_tree(), &"choose" if pull.sign_ahead(_block) else &"error")
				_timer = 0.0
			Part.MAIN when not pull.is_signing(_block):
				if pull.lacks_paper(_block):
					var block := _block   # a moment later the paper may be about another
					_early.press(func() -> bool: return pull.why_not_form(block) == "", _sign.bind(block))
				_sign(_block)


## Esc puts the paper away; the hand has to leave the block before it comes again.
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		_shut = _block
		_show(false)
		get_viewport().set_input_as_handled()


## Open it for `block`, which wants something, and leave it open until the hand was there.
func open_for(block: int) -> void:
	_block = block
	_building = districts.buildings[districts.office_of(block)]
	_shut = -1
	_opened = true
	_stays = S.petition_opened
	_on_left = marks.bounds_of(_building).get_center().x > _screen().x / 2.0
	_show(true)


## The pen stays here, or the player takes it back.
func turn_pen() -> void:
	Sfx.ui(get_tree(), &"choose")
	pen.is_left = not pen.is_left
	_timer = 0.0
	if pen.is_left and not pen.is_known:
		pen.is_known = true
		Voice.say(population.priest.body, D.pen_news % roundi(Economy.S.paperwork_cap), Voice.When.NOW)


func _sign(block: int) -> void:
	Sfx.ui(get_tree(), &"choose" if pull.fill_form(block) else &"error")


func _on_pointed(building: Node3D) -> void:
	var block := districts.block_of(districts.index_of(building)) if building else -1
	if block != _shut:
		_shut = -1
	_pointed = block >= 0 and block != _shut and not frame.is_taken() \
			and (block == _block if _opened and visible else _is_signed(block))
	if _pointed:
		_block = block
		_building = building
		_stays = S.petition_stays
		if not visible:
			_on_left = marks.bounds_of(building).get_center().x > _screen().x / 2.0
			_show(true)


## Is it open for `block`.
func is_for(block: int) -> bool:
	return visible and _block == block


## Is `block` one whose houses sign now.
func _is_signed(block: int) -> bool:
	return pull.targets.has(block) and not pull.is_waiting(block)


func _show(on: bool) -> void:
	visible = on
	_opened = _opened and on
	mission.give_way(on)
	set_process(on)
	_timer = 0.0
	if on:   # or it would lie anywhere for a moment
		_is_folded = false
		_fit()
		position = _place()
	else:
		Pointer.ask(self, false)


func _process(delta: float) -> void:
	var under := get_rect().has_point(get_global_mouse_position())
	if under:
		_stays = S.petition_stays
	elif not _pointed:
		_stays -= delta
	if not (_is_signed(_block) or _opened and wishes.of(_block)) or _stays <= 0.0 or frame.is_taken():
		_show(false)
		return
	Pointer.ask(self, under)
	if wishes.is_glad(_block):
		_told[_block] = _told.get(_block, 0.0) + delta
	_timer -= delta
	var hot := _button_at(get_local_mouse_position()) if under else Part.NONE
	if _timer > 0.0 and hot == _hot and not pull.is_signing(_block):
		return
	_timer = S.refresh
	_hot = hot
	_is_folded = false
	_fit()
	position = _place()
	if not under and not _opened and not wishes.holds_back(_block) and _hides_houses(get_rect()):
		_is_folded = true
		_fit()
		position = _corner(_on_left)
	queue_redraw()


func _fit() -> void:
	_lay_out()
	size = Vector2(S.petition_width, S.petition_foot * (0.4 if _is_folded else 1.0) + maxf(_ends[-1], _button().end.y))


## Does a house of the player's own lie under `paper`.
func _hides_houses(paper: Rect2) -> bool:
	var here := paper.grow(-S.petition_inset)
	return districts.planned_buildings().any(func(building: Node3D) -> bool:
		return districts.block_of(districts.index_of(building)) != _block and here.has_point(marks.bounds_of(building).get_center()))


## Beside the building under the hand: it changes sides only when it would cover it, a house of the
## player's own, or the card of the Fixer at the block's office.
func _place() -> Vector2:
	if _covers(_on_left) > _covers(not _on_left):
		_on_left = not _on_left
	return _corner(_on_left)


func _covers(left: bool) -> int:
	var here := Rect2(_corner(left), size)
	var office := districts.buildings[districts.office_of(_block)]
	return int(here.intersects(marks.bounds_of(_building))) * 2 + int(left and here.position.y < mission.foot()) \
			+ int(breaches.has_fixer(office) and here.intersects(cases.card_of(office))) + int(_hides_houses(here))


func _corner(left: bool) -> Vector2:
	var under := mission.foot() + S.petition_gap if left else 0.0
	var top := minf(maxf(S.petition_top, under), _screen().y - S.petition_margin - size.y)
	return Vector2(S.petition_margin if left
			else forms.clear_to(top, top + size.y) - S.petition_margin - size.x, top)


## The points this block has, or would have if it didn't wait: of two each has its share.
func _pull_here(points := economy.points) -> float:
	return pull.share_once_true(_block, points)


func _is_aimed() -> bool:
	return pull.targets.has(_block)


func _screen() -> Vector2:
	return get_viewport_rect().size


## How much room the slip with what they want takes.
func _wish_height() -> float:
	return S.petition_wish_line if _is_told() else S.petition_wish


## They have it, and the player has read so.
func _is_told() -> bool:
	return _told.get(_block, 0.0) >= S.petition_wish_folds


## Where everything lies: the lines, under the next one the button that signs it, before the first
## that waits what they want, and under all the button that turns the homes to a block they don't
## pull at. Many houses share the height there is.
func _lay_out() -> void:
	var count := _signers()
	_next = districts.joined_in(_block)
	if _is_folded:
		_ends.resize(count)
		_ends.fill(S.petition_folded + S.petition_line)
		_form_top = 0.0   # under the hand it would lie elsewhere
		return
	var waits_from := wishes.anyway(_block) if wishes.of(_block) else -1
	var signs := _is_aimed() and Pull.S.form_on and not wishes.holds_back(_block)
	var rest := S.petition_words + S.petition_foot + (_wish_height() if waits_from >= 0 else 0.0) \
			+ (_form_height() if signs or not _is_aimed() else 0.0)
	var line := clampf((_screen().y - S.petition_margin - S.petition_highest - rest) / count, S.petition_line_least, S.petition_line)
	var y := S.petition_words
	_form_top = 0.0
	_ends.resize(count)
	for k in count:
		if k == waits_from:
			_slip_top = y
			y += _wish_height()
		y += line
		_ends[k] = y
		if k == _next and signs:
			_form_top = y
			y += _form_height()
	if not _is_aimed():
		_form_top = y


## Where line `k` ends.
func _under(k: int) -> float:
	return _ends[k]


## The room the button under a line takes: ahead of the pull it has two lines, and the pen has one of its own under it.
func _form_height() -> float:
	return _main_height() + S.petition_form - S.petition_button + (S.petition_pen_button.y + PEN_GAP if _shows_pen() else 0.0)


func _main_height() -> float:
	if _has_pen():
		return S.petition_pen_box
	return S.petition_button + (S.petition_ahead_more if pull.can_sign_ahead(_block) else 0.0)


## The pen lies in this sheet.
func _has_pen() -> bool:
	return _is_aimed() and pen.signs_in(_block)


## There is a button about it.
func _shows_pen() -> bool:
	return _is_aimed() and (pen.signs_in(_block) or pen.is_offered() and not pull.asks_last(_block))


## The button under the next line, or the one that turns the homes here; an empty one for none.
func _button() -> Rect2:
	if _form_top == 0.0:
		return Rect2()
	var from := _left_of_lines()
	var gap := S.petition_form - S.petition_button
	return Rect2(from, _form_top + gap / 2.0, S.petition_width - S.petition_inset - from, _main_height())


## The one under it that leaves the pen or takes it back; an empty one for none.
func _pen_button() -> Rect2:
	if _form_top == 0.0 or not _shows_pen():
		return Rect2()
	return Rect2(Vector2(_left_of_lines(), _button().end.y + PEN_GAP), S.petition_pen_button)


## The slip with what they want.
func _slip() -> Rect2:
	var from := _left_of_lines() - 4.0
	return Rect2(from, _slip_top + 7.0, S.petition_width - 10.0 - from, _wish_height() - 14.0)


func _wish_button() -> Rect2:
	var slip := _slip()
	var from := S.petition_wish_picture.x + 20.0
	return Rect2(slip.position + Vector2(from, slip.size.y - 46.0), Vector2(slip.size.x - from - 10.0, 36.0))


func _button_at(at: Vector2) -> Part:
	if _pen_button().has_point(at):
		return Part.PEN
	if _button().has_point(at):
		return Part.NONE if _has_pen() else Part.MAIN
	var wish := wishes.of(_block)
	return Part.WISH if wish and not wish.is_true and _wish_button().has_point(at) else Part.NONE


func _left_of_lines() -> float:
	return S.petition_inset + S.petition_prices + S.petition_column + 12.0


func _signers() -> int:
	return districts.block_members(_block).size()


func _draw() -> void:
	if not _is_aimed() and wishes.of(_block) == null or districts.joined_in(_block) >= _signers():
		return
	_lay_out()   # the block may be another one since the last look
	Ink.paper(self, Rect2(Vector2.ZERO, size), S.note_paper, Color(S.ink, 0.35))
	var left := S.petition_inset
	var count := _signers()
	var wish := wishes.of(_block)
	_write(_head, Vector2(left, 32.0), S.petition_signed % [districts.block_name(_block).to_upper(), _next, count]
			if wish or _is_folded else S.petition_header % [districts.block_name(_block).to_upper(), count], LINE_SIZE)
	if _is_folded:
		if _next < count:
			_draw_line(_next, pull.order_of(_block)[_next], _next)
		return
	_write(_title, Vector2(left, 62.0), S.petition_title, 24)
	if districts.has_plot(_block) and wish == null:   # one thing asked for at a time
		_write(_body, Vector2(_left_of_lines(), S.petition_reason_at), S.lawn_reason, LINE_SIZE)
	_draw_column(count)
	var order := pull.order_of(_block)
	var joined := _next
	for k in count:
		_draw_line(k, order[k], joined)
	if wish:
		_draw_wish(wish)
	_draw_main(order)
	var foot := size.y - 14.0
	_write(_number, Vector2(left, foot), _pull_words(), LINE_SIZE)
	var won := districts.settled_count()
	var end := size.x - left
	if won < StageProfile.now().blocks_to_win:
		end = _write_back(_body, Vector2(end, foot), S.petition_block % [won + 1, StageProfile.now().blocks_to_win], LINE_SIZE) - left
	if wish == null:   # else its head says it
		_write_back(_body, Vector2(end, foot), S.strip_joined % [joined, count], LINE_SIZE)


## The button that signs for the next one, asks for the last word or turns the homes here.
func _draw_main(order: Array[int]) -> void:
	var button := _button()
	button.position.x += _early.shift()
	if _form_top > 0.0 and _shows_pen():
		PayButton.draw(self, _pen_button(), S.petition_pen_take if _has_pen() else S.petition_pen_leave % roundi(Economy.S.paperwork_cap), true, _hot == Part.PEN,
				S.tape_color)
	if _form_top > 0.0 and _has_pen():
		_draw_pen_box(button)
		_draw_pen(order[_next])
	elif not _is_aimed():
		var why := pull.why_not(_block)
		PayButton.draw(self, button, S.petition_aim if why == "" else BuildingTooltip.sentence(why), why == "",
				_hot == Part.MAIN)
	elif _form_top > 0.0 and pull.waits_last(_block):
		PayButton.draw(self, button, S.strip_last, true, _hot == Part.MAIN)
	elif _form_top > 0.0 and pull.is_ahead(_block):
		PayButton.draw(self, button, S.petition_paid % roundi(pull.needed_for(_block)), false, false)
	elif _form_top > 0.0 and pull.can_sign_ahead(_block):
		PayButton.draw_two(self, button, S.petition_ahead, "{paper} %d" % roundi(Pull.S.form_paperwork),
				S.petition_ahead_when % [roundi(pull.needed_for(_block)), roundi(_pull_here())], _hot == Part.MAIN)
	elif _form_top > 0.0:
		PayButton.draw(self, button, "%s {paper} %d" % [sign_words(population.head_of(
				districts.buildings[order[_next]]), districts.is_key(order[_next])), roundi(Pull.S.form_paperwork)],
				pull.why_not_form(_block) == "" or pull.is_signing(_block), _hot == Part.MAIN)
		if pull.is_signing(_block) or pull.why_not_form(_block) == "":
			_draw_pen(order[_next])


## When the pen signs here, and what is missing for it.
func _draw_pen_box(box: Rect2) -> void:
	Ink.dashed(self, box, S.ink)
	_write(_body, box.position + Vector2(14.0, 25.0), S.petition_pen_fixer if pen.waits_for_fixer(_block) else S.petition_pen_words, 18)
	var papers := pull.faith.belief_pool
	var most := Economy.S.paperwork_cap
	var words := S.petition_pen_sum % [floori(papers), roundi(most)]
	if not pull.is_pulling(_block):
		words = S.petition_ahead_when % [roundi(pull.needed_for(_block)), roundi(_pull_here())]
	elif papers >= most - 0.5 and pen.next_block() == _block:
		words = S.petition_pen_soon % [roundi(papers), ceili(pen.signs_in_seconds())]
	_write(_body, box.position + Vector2(14.0, 49.0), words, LINE_SIZE)


## The pull there is, and where it is when it isn't here.
func _pull_words() -> String:
	if not wishes.holds_back(_block) or not _is_aimed():
		return S.petition_pull % roundi(_pull_here())
	if pull.target >= 0 and not wishes.holds_back(pull.target):
		return S.petition_elsewhere % districts.block_name(pull.target)
	return S.petition_still % roundi(_pull_here())


## What they want, a big tick over it once they have it.
func _draw_wish(wish: Wishes.Wish) -> void:
	var slip := _slip()
	draw_set_transform(slip.get_center(), deg_to_rad(S.petition_wish_tilt))
	Ink.paper(self, Rect2(-slip.size / 2.0, slip.size), S.note_paper.lightened(0.5), S.ink)
	draw_set_transform(Vector2.ZERO)
	if _is_told():
		var wide := slip.size.y - 4.0
		WishCards.draw_tick(self, Rect2(slip.end - Vector2(wide + 8.0, wide + 2.0), Vector2.ONE * wide))
		_write(_pen, Vector2(slip.position.x + 12.0, slip.end.y - 9.0), wish.kind.title, S.petition_hand - 1, S.blue)
		return
	var picture := Rect2(slip.position + Vector2(10.0, (slip.size.y - S.petition_wish_picture.y) / 2.0), S.petition_wish_picture)
	cards.draw_picture(self, picture, wish.kind)
	var at := Vector2(picture.end.x + 12.0, slip.position.y + 26.0)
	var asks := Favour.S.not_a_word if wish.kind.sort == WishKind.Sort.WORD and favour.was_in(_block) else wishes.says(_block).asks
	var lines := (S.wish_heard % wish.kind.heard if wish.is_true else asks).split("\n")
	for k in lines.size():
		_write(_pen, at + Vector2(0.0, k * 23.0), lines[k], S.petition_hand - 1, S.blue)
	if wish.is_true:
		WishCards.draw_tick(self, picture)
		return
	var why := help.why_not(_block)
	# Yellow is what goes on from here: the button for the next line has it while there is one.
	PayButton.draw(self, _wish_button(), help.button(_block) if why == "" else BuildingTooltip.sentence(why), why == "",
			_hot == Part.WISH, S.yellow if _is_aimed() and _form_top == 0.0 else S.tape_color)


## The pull so far, against what each line asks for; pale while it doesn't count here.
func _draw_column(count: int) -> void:
	var r := Rect2(S.petition_inset + S.petition_prices, S.petition_words, S.petition_column,
			_under(count - 1) - S.petition_words)
	draw_rect(r, S.note_paper.lightened(0.5))
	var reached := _depth(_pull_here())
	var ink := S.wish_signs if wishes.holds_back(_block) or not _is_aimed() else S.freedom
	draw_rect(Rect2(r.position, Vector2(r.size.x, reached - r.position.y)), ink)
	# Hatched: what the people still moving in will add.
	var to := _depth(_pull_here(economy.points_to_be))
	var y0 := reached
	while y0 < to:
		draw_line(Vector2(r.position.x, y0 + Ink.HATCH), Vector2(r.end.x, y0), ink, 2.0, true)
		y0 += Ink.HATCH
	draw_rect(r, S.ink, false, 1.5)
	UiIcon.draw_on(self, UiIcon.Kind.PULL, Rect2(r.get_center().x - S.petition_magnet / 2.0,
			r.position.y - S.petition_magnet - 3.0, S.petition_magnet, S.petition_magnet))
	for k in range(1, count + 1):
		var y := _under(k - 1)
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), S.ink, 1.5)
		_write_back(_number, Vector2(r.position.x - 6.0, y + 5.0), str(roundi(pull.price(_block) * k)), LINE_SIZE)


## How far down the column `points` reach.
func _depth(points: float) -> float:
	var lines := clampf(points / pull.price(_block), 0.0, _signers())
	var whole := floori(lines)
	var from := _under(whole - 1) if whole > 0 else S.petition_words
	return from if whole == _signers() else lerpf(from, _under(whole), lines - whole)


func _draw_line(k: int, index: int, joined: int) -> void:
	var from := _left_of_lines()
	var to := size.x - S.petition_inset
	var y := _under(k)
	var line := Vector2(from + 4.0, y - 8.0)
	var wish := wishes.of(_block)
	if wish and not wish.is_true and k >= maxi(wishes.anyway(_block), joined):   # they wait
		draw_dashed_line(Vector2(from, y), Vector2(to, y), S.muted, 1.5, 5.0)
		_write(_body, line, _signature(k, index), S.petition_waits_font, S.muted)
		return
	if k == _next and pull.is_pulling(_block):
		draw_rect(Rect2(from, y - S.petition_line, to - from, S.petition_line + (_form_height() if _form_top > 0.0 else 0.0)),
				Color(S.yellow, 0.3))
	draw_line(Vector2(from, y), Vector2(to, y), S.ink, 1.5)
	var ink := S.petition_inks[k % S.petition_inks.size()]
	if k < joined:
		_write(_pen, line, _signature(k, index), S.petition_hand, ink)
		_draw_tick(Vector2(to - 14.0, y - 14.0))
	elif k == _next and pull.is_pulling(_block):
		_write(_pen, line, _written(k, index), S.petition_hand, ink)
		if pull.waits_last(_block):
			_write_back(_body, Vector2(to, y - 8.0), S.last_waits, LINE_SIZE)
		elif inspectors.is_watching():
			_write_back(_body, Vector2(to, y - 8.0), S.strip_watched, LINE_SIZE)
		elif not pull.is_signing(_block):
			_write_back(_number, Vector2(to, y - 8.0), S.petition_time % ceili(
					(1.0 - pull.progress_of(index)) * pull.join_seconds(_block)), 20)
	elif k == _next and pull.is_ahead(_block):
		_write(_pen, line, _signature(k, index), S.petition_hand, ink)
	elif k == _next and pull.can_sign_ahead(_block):   # in pencil: the button says what is missing
		_write(_pen, line, _signature(k, index), S.petition_hand, S.muted)
	elif pull.price(_block) * (k + 1) > _pull_here() and (k == joined or pull.price(_block) * k <= _pull_here()):
		var more := pull.price(_block) * (k + 1) - _pull_here()
		var homes := ceili(more / rooms.settings.home_points())
		_write_back(_body, Vector2(to, y - 8.0), S.petition_more % [ceili(more), homes,
				"" if homes == 1 else "s"], LINE_SIZE)


## What there is of the name of line `k`, building `index`, which is being written.
func _written(k: int, index: int) -> String:
	var whole := _signature(k, index)
	var share := pull.progress_of(index)
	if wishes.is_glad(_block):   # nobody hesitates any more
		share = clampf(1.0 - (1.0 - share) * pull.join_seconds(_block) / S.petition_glad_writes, 0.0, 1.0)
	return whole.left(ceili(whole.length() * share))


## The pen where the name of building `index` ends, in the glove when it is about to write.
func _draw_pen(index: int) -> void:
	var at := Vector2(_left_of_lines() + 8.0 + _pen.get_string_size(_written(_next, index), HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, S.petition_hand).x, _under(_next) - 6.0)
	var end := at + S.petition_pen
	draw_line(at, end, S.ink, 9.0, true)
	draw_line(at + S.petition_pen * 0.2, end - S.petition_pen * 0.04, S.blue, 6.0, true)
	if not _has_pen() and (_hot == Part.MAIN or pull.is_signing(_block)):
		draw_set_transform(at + S.petition_pen * 0.55, S.petition_glove_turn)
		draw_texture_rect(S.glove_texture, Rect2(Vector2(-S.petition_glove.x * 0.45, 0.0), S.petition_glove), false)
		draw_set_transform(Vector2.ZERO)


## Who signs for building `index`: somebody who lives there, or the whole office.
func _signature(k: int, index: int) -> String:
	if districts.is_key(index):
		return S.petition_office
	var who := population.head_of(districts.buildings[index])
	return S.petition_names[k % S.petition_names.size()] % (who.full_name() if who else S.petition_nobody)


func _draw_tick(at: Vector2) -> void:
	draw_polyline(PackedVector2Array([at, at + Vector2(4.0, 5.0), at + Vector2(12.0, -7.0)]), S.ink, 2.0, true)


func _write(font: Font, at: Vector2, text: String, tall: int, ink := S.ink) -> void:
	IconText.draw(self, at, text, font, tall, ink)


## Written so that it ends at `at`; returns where it starts.
func _write_back(font: Font, at: Vector2, text: String, tall: int) -> float:
	return IconText.draw_back(self, at, text, font, tall, S.ink)
