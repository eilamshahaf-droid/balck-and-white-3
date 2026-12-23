class_name Petition
extends Control
## The petition the block being won signs, beside the building under the hand: a line for
## every building with the pull it asks for, next to a column that shows the pull there is.
## Who has joined has signed; the one joining now writes its name as it goes; the first
## line the pull doesn't reach says what is missing and what would bring it. Under the name
## being written stand the time it takes now, and what the hand and more pull would make it.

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

var _building: Node3D   # the one under the hand, in the block being won
var _on_left := true
var _timer := 0.0
var _signing := -1       # the line being signed

@onready var _head: Font = get_theme_font(&"font", &"FormHeader")
@onready var _title: Font = get_theme_font(&"font", &"Heading")
@onready var _body: Font = get_theme_font(&"font", &"Label")
@onready var _number: Font = get_theme_font(&"font", &"Number")
@onready var _pen: Font = get_theme_font(&"font", &"Handwriting")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)
	tooltip.pointed.connect(_on_pointed)


func _on_pointed(building: Node3D) -> void:
	var there := building != null and pull.target >= 0 \
			and districts.block_of(districts.index_of(building)) == pull.target
	if there and not visible:
		_on_left = marks.bounds_of(building).get_center().x > _screen().x / 2.0
	_building = building if there else null
	visible = there
	mission.give_way(there)
	set_process(there)
	_timer = 0.0


func _process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	if pull.target < 0:   # the last one signed
		_on_pointed(null)
		return
	_timer = S.refresh
	_signing = districts.joined_in(pull.target) if pull.is_pulling() else -1
	size = Vector2(S.petition_width, _under(_signers() - 1) + S.petition_foot)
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
	var office := districts.buildings[districts.office_of(pull.target)]
	return int(here.intersects(marks.bounds_of(_building))) * 2 \
			+ int(breaches.has_fixer(office) and here.intersects(cases.card_of(office)))


func _corner(left: bool) -> Vector2:
	var under := mission.get_rect().end.y + S.petition_gap if left else 0.0
	var top := minf(maxf(S.petition_top, under), _screen().y - S.petition_margin - size.y)
	return Vector2(S.petition_margin if left
			else forms.clear_to(top, top + size.y) - S.petition_margin - size.x, top)


func _screen() -> Vector2:
	return get_viewport_rect().size


## Where line `k` ends: the one being signed is taller.
func _under(k: int) -> float:
	return S.petition_words + (k + 1) * S.petition_line \
			+ (S.petition_slips if _signing >= 0 and k >= _signing else 0.0)


func _signers() -> int:
	return districts.block_members(pull.target).size()


func _draw() -> void:
	if pull.target < 0:
		return
	Ink.paper(self, Rect2(Vector2.ZERO, size), S.note_paper, Color(S.ink, 0.35))
	var left := S.petition_inset
	var count := _signers()
	_write(_head, Vector2(left, 32.0), S.petition_header % count, LINE_SIZE)
	_write(_title, Vector2(left, 62.0), S.petition_title, 24)
	_draw_column(count)
	var order := pull.order_of(pull.target)
	var joined := districts.joined_in(pull.target)
	for k in count:
		_draw_line(k, order[k], joined)
	var foot := size.y - 14.0
	_write(_number, Vector2(left, foot), S.petition_pull % roundi(economy.points), LINE_SIZE)
	_write_back(_body, Vector2(size.x - left, foot), S.strip_joined % [joined, count], LINE_SIZE)


## The pull so far, against what each line asks for.
func _draw_column(count: int) -> void:
	var r := Rect2(S.petition_inset + S.petition_prices, S.petition_words, S.petition_column,
			_under(count - 1) - S.petition_words)
	draw_rect(r, S.note_paper.lightened(0.5))
	var reached := _depth(economy.points)
	draw_rect(Rect2(r.position, Vector2(r.size.x, reached - r.position.y)), S.freedom)
	# Hatched: what the people still moving in will add.
	var to := _depth(economy.points_to_be)
	var y0 := reached
	while y0 < to:
		draw_line(Vector2(r.position.x, y0 + Ink.HATCH), Vector2(r.end.x, y0), S.freedom, 2.0, true)
		y0 += Ink.HATCH
	draw_rect(r, S.ink, false, 1.5)
	for k in range(1, count + 1):
		var y := _under(k - 1)
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), S.ink, 1.5)
		_write_back(_number, Vector2(r.position.x - 6.0, y + 5.0), str(roundi(pull.price() * k)), LINE_SIZE)


## How far down the column `points` reach.
func _depth(points: float) -> float:
	var lines := clampf(points / pull.price(), 0.0, _signers())
	var whole := floori(lines)
	var from := _under(whole - 1) if whole > 0 else S.petition_words
	return from if whole == _signers() else lerpf(from, _under(whole), lines - whole)


func _draw_line(k: int, index: int, joined: int) -> void:
	var from := S.petition_inset + S.petition_prices + S.petition_column + 12.0
	var to := size.x - S.petition_inset
	var y := _under(k)
	if k == _signing:
		draw_rect(Rect2(from, _under(k - 1) if k > 0 else S.petition_words, to - from, S.petition_line + S.petition_slips),
				Color(S.yellow, 0.3))
	draw_line(Vector2(from, y), Vector2(to, y), S.ink, 1.5)
	var ink := S.petition_inks[k % S.petition_inks.size()]
	var pen := Vector2(from + 4.0, y - 8.0)
	if k < joined:
		_write(_pen, pen, _signature(k, index), S.petition_hand, ink)
		_draw_tick(Vector2(to - 14.0, y - 14.0))
	elif k == _signing:
		var name_line := _signature(k, index)
		draw_string(_pen, pen - Vector2(0.0, S.petition_slips),
				name_line.left(ceili(name_line.length() * pull.progress_of(index))),
				HORIZONTAL_ALIGNMENT_LEFT, to - pen.x - 8.0, S.petition_hand, ink)
		_draw_hurry(Vector2(from + 4.0, y - 11.0), index)
	elif pull.price() * (k + 1) > economy.points and (k == joined or pull.price() * k <= economy.points):
		var more := pull.price() * (k + 1) - economy.points
		var homes := ceili(more / rooms.settings.home_points())
		_write_back(_body, Vector2(to, y - 8.0), S.petition_more % [ceili(more), homes,
				"" if homes == 1 else "s"], LINE_SIZE)


## The time building `index` still takes, and the slips of what would make it shorter.
func _draw_hurry(at: Vector2, index: int) -> void:
	if inspectors.is_watching():
		_write(_body, at, S.strip_watched, LINE_SIZE)
		return
	var left := 1.0 - pull.progress_of(index)
	var x := IconText.draw(self, at, "%d s" % ceili(left * pull.join_seconds()), _number, 20, S.ink) + 12.0
	if pull.seconds_at(economy.points) <= Pull.S.fastest_seconds:
		return
	if not pull.is_helped():   # with the hand there the big number says it already
		x = _draw_slip(Vector2(x, at.y), S.petition_slip_hand % ceili(left * pull.helped_seconds()))
	# More pull hurries them only once there is enough for the whole block.
	var more := pull.whole_price() * 1.5 - economy.points
	if economy.points >= pull.whole_price() and more > 0.0:
		_draw_slip(Vector2(x, at.y), S.petition_slip_pull % [ceili(more),
				ceili(left * pull.seconds_at(economy.points + more))])


## Returns where the next one goes.
func _draw_slip(at: Vector2, text: String) -> float:
	var r := Rect2(at + Vector2(0.0, -19.0), Vector2(IconText.width(text, _number, LINE_SIZE) + 14.0, 26.0))
	draw_rect(r, Color.WHITE)
	draw_rect(r, S.ink, false, 1.5)
	_write(_number, at + Vector2(7.0, 0.0), text, LINE_SIZE)
	return r.end.x + 8.0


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
