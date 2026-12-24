class_name Petition
extends Control
## The petition the block being won signs, beside the building under the hand: a line for
## every building with the pull it asks for, next to a column that shows the pull there is.
## Who has joined has signed; the one joining now writes its name as it goes, with the time it
## still takes; the first line the pull doesn't reach says what is missing and what would
## bring it. Under the next line is the button to sign for them: the glove writes the rest of
## the name, and that house joins at once. It stays while the hand is on its way to it. It gives
## way to whatever the player opens (DeskFrame), and a block that waits its turn has none.

const Sfx := preload("res://scripts/sfx.gd")
const S: UiSettings = preload("res://data/ui.tres")
const LINE_SIZE := 16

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

var _building: Node3D   # the one under the hand, or the last that was, in a block being won
var _block := -1         # that block
var _stays := 0.0        # seconds it still waits for the hand
var _pointed := false    # the hand is over the block now
var _hot := false        # and on the button
var _on_left := true
var _timer := 0.0
var _next := 0           # the line signed next
var _early := EarlyClick.new()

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
static func sign_words(who: Resident, office: bool) -> String:
	var fallback := S.petition_sign_office if office else S.petition_sign_nobody
	return S.petition_sign % (who.first_name if who and not office else fallback)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		if _button().has_point((event as InputEventMouseButton).position) and not pull.is_signing(_block):
			if pull.lacks_paper(_block):
				_early.press(func() -> bool: return pull.why_not_form(_block) == "", _sign)
			_sign()


func _sign() -> void:
	Sfx.ui(get_tree(), &"choose" if pull.fill_form(_block) else &"error")


func _on_pointed(building: Node3D) -> void:
	_pointed = building != null and not frame.is_taken() and _is_signed(districts.block_of(districts.index_of(building)))
	if _pointed:
		_block = districts.block_of(districts.index_of(building))
		_building = building
		_stays = S.petition_stays
		if not visible:
			_on_left = marks.bounds_of(building).get_center().x > _screen().x / 2.0
			_show(true)


## Is `block` one whose houses sign now.
func _is_signed(block: int) -> bool:
	return pull.targets.has(block) and not pull.is_waiting(block)


func _show(on: bool) -> void:
	visible = on
	mission.give_way(on)
	set_process(on)
	_timer = 0.0
	if not on:
		Pointer.ask(self, false)


func _process(delta: float) -> void:
	var under := get_rect().has_point(get_global_mouse_position())
	if under:
		_stays = S.petition_stays
	elif not _pointed:
		_stays -= delta
	if not _is_signed(_block) or _stays <= 0.0 or frame.is_taken():
		_show(false)
		return
	Pointer.ask(self, under)
	_timer -= delta
	var hot := under and _button().has_point(get_local_mouse_position())
	if _timer > 0.0 and hot == _hot and not pull.is_signing(_block):
		return
	_timer = S.refresh
	_hot = hot
	_next = districts.joined_in(_block)
	# The button stands under the last line too, when that is the next one.
	size = Vector2(S.petition_width, S.petition_foot
			+ (_button().end.y if _next == _signers() - 1 and Pull.S.form_on else _under(_signers() - 1)))
	position = _place()
	queue_redraw()


## Beside the building under the hand: it changes sides only when it would cover it, or the
## card of the Fixer at the block's office.
func _place() -> Vector2:
	if _covers(_on_left) > _covers(not _on_left):
		_on_left = not _on_left
	return _corner(_on_left)


func _covers(left: bool) -> int:
	var here := Rect2(_corner(left), size)
	var office := districts.buildings[districts.office_of(_block)]
	return int(here.intersects(marks.bounds_of(_building))) * 2 \
			+ int(breaches.has_fixer(office) and here.intersects(cases.card_of(office)))


func _corner(left: bool) -> Vector2:
	var under := mission.foot() + S.petition_gap if left else 0.0
	var top := minf(maxf(S.petition_top, under), _screen().y - S.petition_margin - size.y)
	return Vector2(S.petition_margin if left
			else forms.clear_to(top, top + size.y) - S.petition_margin - size.x, top)


## The points this block has: of two each has its share.
func _pull_here() -> float:
	return pull.share_of(_block)


func _screen() -> Vector2:
	return get_viewport_rect().size


## Where line `k` ends; under the next one is the button.
func _under(k: int) -> float:
	return S.petition_words + (k + 1) * S.petition_line + (S.petition_form if k > _next and Pull.S.form_on else 0.0)


## The button under the next line.
func _button() -> Rect2:
	var from := _left_of_lines()
	return Rect2(from, _under(_next) + (S.petition_form - S.petition_button) / 2.0,
			S.petition_width - S.petition_inset - from, S.petition_button)


func _left_of_lines() -> float:
	return S.petition_inset + S.petition_prices + S.petition_column + 12.0


func _signers() -> int:
	return districts.block_members(_block).size()


func _draw() -> void:
	if not pull.targets.has(_block) or districts.joined_in(_block) >= _signers():
		return
	_next = districts.joined_in(_block)   # the block may be another one since the last look
	Ink.paper(self, Rect2(Vector2.ZERO, size), S.note_paper, Color(S.ink, 0.35))
	var left := S.petition_inset
	var count := _signers()
	_write(_head, Vector2(left, 32.0), S.petition_header % count, LINE_SIZE)
	_write(_title, Vector2(left, 62.0), S.petition_title, 24)
	if districts.has_plot(_block):
		_write(_body, Vector2(_left_of_lines(), S.petition_reason_at), S.lawn_reason, LINE_SIZE)
	_draw_column(count)
	var order := pull.order_of(_block)
	var joined := districts.joined_in(_block)
	for k in count:
		_draw_line(k, order[k], joined)
	if Pull.S.form_on:
		var button := _button()
		button.position.x += _early.shift()
		PayButton.draw(self, button, "%s {paper} %d" % [sign_words(population.head_of(
				districts.buildings[order[_next]]), districts.is_key(order[_next])), roundi(Pull.S.form_paperwork)],
				pull.why_not_form(_block) == "" or pull.is_signing(_block), _hot)
	if pull.is_signing(_block) or pull.why_not_form(_block) == "" and Pull.S.form_on:
		_draw_pen(order[_next])
	var foot := size.y - 14.0
	_write(_number, Vector2(left, foot), S.petition_pull % roundi(_pull_here()), LINE_SIZE)
	_write_back(_body, Vector2(size.x - left, foot), S.strip_joined % [joined, count], LINE_SIZE)


## The pull so far, against what each line asks for.
func _draw_column(count: int) -> void:
	var r := Rect2(S.petition_inset + S.petition_prices, S.petition_words, S.petition_column,
			_under(count - 1) - S.petition_words)
	draw_rect(r, S.note_paper.lightened(0.5))
	var reached := _depth(_pull_here())
	draw_rect(Rect2(r.position, Vector2(r.size.x, reached - r.position.y)), S.freedom)
	# Hatched: what the people still moving in will add.
	var to := _depth(pull.share_of(_block, economy.points_to_be))
	var y0 := reached
	while y0 < to:
		draw_line(Vector2(r.position.x, y0 + Ink.HATCH), Vector2(r.end.x, y0), S.freedom, 2.0, true)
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
	if k == _next and pull.is_pulling(_block):
		draw_rect(Rect2(from, y - S.petition_line, to - from, S.petition_line + (S.petition_form if Pull.S.form_on else 0.0)),
				Color(S.yellow, 0.3))
	draw_line(Vector2(from, y), Vector2(to, y), S.ink, 1.5)
	var ink := S.petition_inks[k % S.petition_inks.size()]
	var pen := Vector2(from + 4.0, y - 8.0)
	if k < joined:
		_write(_pen, pen, _signature(k, index), S.petition_hand, ink)
		_draw_tick(Vector2(to - 14.0, y - 14.0))
	elif k == _next and pull.is_pulling(_block):
		_write(_pen, pen, _written(k, index), S.petition_hand, ink)
		if inspectors.is_watching():
			_write_back(_body, Vector2(to, y - 8.0), S.strip_watched, LINE_SIZE)
		elif not pull.is_signing(_block):
			_write_back(_number, Vector2(to, y - 8.0), S.petition_time % ceili(
					(1.0 - pull.progress_of(index)) * pull.join_seconds(_block)), 20)
	elif pull.price(_block) * (k + 1) > _pull_here() and (k == joined or pull.price(_block) * k <= _pull_here()):
		var more := pull.price(_block) * (k + 1) - _pull_here()
		var homes := ceili(more / rooms.settings.home_points())
		_write_back(_body, Vector2(to, y - 8.0), S.petition_more % [ceili(more), homes,
				"" if homes == 1 else "s"], LINE_SIZE)


## What there is of the name of line `k`, building `index`, which is being written.
func _written(k: int, index: int) -> String:
	var whole := _signature(k, index)
	return whole.left(ceili(whole.length() * pull.progress_of(index)))


## The pen where the name of building `index` ends, in the glove when it is about to write.
func _draw_pen(index: int) -> void:
	var at := Vector2(_left_of_lines() + 8.0 + _pen.get_string_size(_written(_next, index), HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, S.petition_hand).x, _under(_next) - 6.0)
	var end := at + S.petition_pen
	draw_line(at, end, S.ink, 9.0, true)
	draw_line(at + S.petition_pen * 0.2, end - S.petition_pen * 0.04, S.blue, 6.0, true)
	if _hot or pull.is_signing(_block):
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
