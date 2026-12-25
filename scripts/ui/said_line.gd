class_name SaidLine
extends CanvasLayer
## The one place where anybody in the city speaks: a paper at the bottom of the screen, in the middle (in a house
## at its right, under the numbers), with a face, a name and what they say; the speaker has a speech mark over them meanwhile. One line at a
## time. One more waits for its turn, and is dropped when that doesn't come in time. A line doesn't lie on
## another paper either: while one is open there, and while the desk is hushed, it waits. What the Secretary or
## City Hall says for no reason of the hand's waits until its men are fewer (DeskFrame.is_rush).

const S: SaidSettings = preload("res://data/said.tres")
const U: UiSettings = preload("res://data/ui.tres")

## One line on its way.
class Line:
	var voice: StringName
	var words: String
	var rows := PackedStringArray()   # as it stands on the paper
	var in_house := false             # broken for the paper in a house
	var about_shown := false          # with what a click does under it
	var speaker: Node3D               # null for a voice from nowhere
	var picture: Texture2D            # beside it, what to do
	var about: Node3D                 # the house a click opens, or the Sight it flies to
	var stays := 0.0
	var reads := 0.0                  # seconds until it can have been read
	var waits := 0.0
	var cuts := false                 # it answers the hand

@export var frame: DeskFrame
@export var editor: RoomEditor
@export var yawn: YawnPapers
@export var favour: FavourPapers
@export var signs: InspectorSigns
@export var hand: GodHand
@export var camera: Camera3D

var _now: Line
var _next: Line
var _later: Array[Line] = []   # until City Hall's men are fewer
var _age := 0.0
var _hidden := 0.0   # seconds the line couldn't be seen
var _mumbled: Dictionary[String, float] = {}
var _clock := 0.0
var _paper := Control.new()


func _ready() -> void:
	add_to_group(Voice.GROUP)
	_paper.theme = preload("res://data/ui_theme.tres")
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.draw.connect(_draw_line)
	add_child(_paper)
	_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hand.papers.append(func(at: Vector2) -> Node3D: return _now.about if taken().has_point(at) else null)
	hand.shields.append(func(at: Vector2) -> bool: return taken().has_point(at))
	_paper.visible = false


## In a house the hand asks nobody for a click: the line takes its own.
func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT or not editor.visible \
			or not _is_link() or not taken().has_point(click.position):
		return
	get_viewport().set_input_as_handled()
	if _now.about is Sight:
		editor.close()
		(_now.about as Sight).look(hand.rig)
	else:
		editor.open(_now.about)


## Does a click on the line do something.
func _is_link() -> bool:
	return _now != null and is_instance_valid(_now.about) and not editor.is_in(_now.about)


## Does nobody speak, and nobody wait to.
func is_free() -> bool:
	return _now == null and _next == null


## Who speaks now, or null.
func who_speaks() -> Node3D:
	return _now.speaker if _now and is_instance_valid(_now.speaker) else null


## Where the line lies; empty while there is none.
func taken() -> Rect2:
	return _place() if _now and _paper.visible else Rect2()


## `voice` says `words` when it is its turn, as Voice asks; `speaker` is null for one not in sight, and a click
## on the line opens the house `about`.
func take(voice: StringName, words: String, speaker: Node3D, when: Voice.When, about: Node3D = null,
		picture: Texture2D = null) -> void:
	if when == Voice.When.MUMBLED:
		if not is_free() or _mumbled.get(words, -INF) > _clock - S.mumbles_again:
			return
		_mumbled[words] = _clock
	if _now and _now.words == words or _next and _next.words == words:
		return
	var line := Line.new()
	line.voice = voice
	line.words = words
	line.speaker = speaker
	line.about = about
	line.picture = picture
	var count := words.split(" ", false).size()
	line.stays = S.stays + S.per_word * count
	line.reads = S.read_word * count
	line.cuts = when == Voice.When.NOW
	line.waits = S.answers_wait if line.cuts else S.waits
	if when == Voice.When.IN_TURN and frame.is_rush() and S.chatters.has(voice):
		line.waits = S.later_waits
		_later.append(line)
		if _later.size() > S.later_most:
			_later.pop_front()
		return
	if _next and when == Voice.When.IN_TURN:
		return
	_break(line)
	if _now == null or line.cuts and _age >= _now.reads:
		_start(line)
	else:
		_next = line


## The line that stands goes now, and nothing waits after it.
func fall_silent() -> void:
	_next = null
	_later.clear()
	if _now:
		_now.stays = minf(_now.stays, _age + S.goes)


func _start(line: Line) -> void:
	_now = line
	_age = 0.0
	_hidden = 0.0


func _break(line: Line) -> void:
	line.in_house = editor.visible
	line.rows = _broken("\"%s\"" % line.words, editor.said_room().size.x - S.margin.x * 2.0 - S.face_size - S.gap if line.in_house else S.widest)
	line.about_shown = _is_link()
	if line.about_shown:
		line.rows.append(S.looks if line.about is Sight else S.opens)


## `words` in rows no wider than `widest`, two of them about as long as each other.
func _broken(words: String, widest: float) -> PackedStringArray:
	var font := _paper.get_theme_font(&"font", &"Label")
	var wide := func(row: String) -> float:
		return font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.font).x
	var whole: float = wide.call(words)
	var most := whole / ceilf(whole / widest) * 1.12
	var rows := PackedStringArray([""])
	for word in words.split(" ", false):
		var longer := (rows[-1] + " " + word).strip_edges()
		if rows[-1] != "" and wide.call(longer) > minf(most, widest):
			rows.append(word)
		else:
			rows[-1] = longer
	return rows


func _process(delta: float) -> void:
	_clock += delta
	if _next:
		_next.waits -= delta
		if _next.waits <= 0.0:
			_next = null
	for line in _later:
		line.waits -= delta
	if not _later.is_empty() and is_free() and not frame.is_rush(U.rush_news):
		var line: Line = _later.pop_front()
		if line.waits > 0.0:
			_break(line)
			_start(line)
	if _now == null:
		return
	if _is_blocked():
		_paper.visible = false
		_hidden += delta
		if _hidden > S.waits:
			_end()
		return
	if _now.in_house != editor.visible or _now.about_shown != _is_link():
		_break(_now)
	_paper.visible = true
	_age += delta
	if _age >= _now.stays or _next and _next.cuts and _age >= _now.reads:
		_end()
	_paper.queue_redraw()


func _end() -> void:
	if _next:
		_start(_next)
		_next = null
	else:
		_now = null
		_paper.visible = false


## Is there no room for a line: the desk is hushed, or another paper lies there.
func _is_blocked() -> bool:
	if yawn.is_open() or yawn.has_form() or favour.is_open() or frame.windows.is_open() or frame.edict_cards.visible:
		return true
	if _now.about and not editor.visible and not frame.strip.is_visible_in_tree():
		return true   # the desk is gone, and with it whatever there was to show
	return not editor.visible and (frame.help.is_open() or frame.is_on_paper(_place()))


func _place() -> Rect2:
	var font := _paper.get_theme_font(&"font", &"Label")
	var wide := _paper.get_theme_font(&"font", &"Number").get_string_size(S.name_of(_now.voice), HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			S.name_font).x
	for row in _now.rows:
		wide = maxf(wide, font.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.font).x)
	if _now.picture:
		wide += S.shown_gap + S.shown_high * _now.picture.get_size().aspect()
	var tall := maxf(S.face_size, S.name_font * 1.2 + _now.rows.size() * S.line_high)
	var r := Rect2(Vector2.ZERO, Vector2(S.margin.x * 2.0 + S.face_size + S.gap + wide, tall + S.margin.y * 2.0))
	if editor.visible:
		var room := editor.said_room()
		r.position = Vector2(room.position.x, minf(room.position.y, room.end.y - r.size.y))
	else:
		r.position = Vector2(roundf((_paper.size.x - r.size.x) / 2.0), roundf(_paper.size.y - S.foot - r.size.y))
	return r


func _draw_line() -> void:
	if _now == null:
		return
	if not editor.visible:
		_draw_mark()
	var r := _place()
	var up := ease(clampf(_age / S.hops, 0.0, 1.0), 0.4)
	var over := sin(clampf(_age / S.hops, 0.0, 1.0) * PI) * 8.0   # it hops a little too high
	r.position.y += (1.0 - up) * (r.size.y + S.foot) - over
	var fades := clampf((_now.stays - _age) / S.goes, 0.0, 1.0) if _next == null else 1.0
	_paper.modulate.a = fades
	var hot := _now.about_shown and r.has_point(_paper.get_local_mouse_position())
	if _now.about_shown:   # a click on it does something
		r = Ink.button(_paper, r, S.paper, hot)
	else:
		Ink.paper(_paper, r, S.paper)
	if hot:
		_paper.draw_rect(r.grow(2.0), U.yellow, false, 4.0)
	if _now.picture:
		var shown := Vector2(S.shown_high * _now.picture.get_size().aspect(), S.shown_high)
		_paper.draw_texture_rect(_now.picture, Rect2(Vector2(r.end.x - S.margin.x - shown.x, r.get_center().y - shown.y / 2.0), shown), false)
	var face := Rect2(r.position + S.margin, Vector2.ONE * S.face_size)
	_paper.draw_texture_rect(S.face(_now.voice), face, false)
	_paper.draw_rect(face, U.ink, false, 2.0)
	var at := Vector2(face.end.x + S.gap, r.position.y + S.margin.y + S.name_font * 0.8)
	_paper.draw_string(_paper.get_theme_font(&"font", &"Number"), at, S.name_of(_now.voice), HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			S.name_font, U.ink)
	at.y += S.line_high
	for k in _now.rows.size():
		var row := _now.rows[k]
		if _now.about_shown and k == _now.rows.size() - 1:
			var wide := _paper.get_theme_font(&"font", &"Label").get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.font).x
			_paper.draw_line(at + Vector2(0.0, 3.0), at + Vector2(wide, 3.0), U.ink, 1.5)
		_paper.draw_string(_paper.get_theme_font(&"font", &"Label"), at, row, HORIZONTAL_ALIGNMENT_LEFT, -1.0, S.font, U.ink)
		at.y += S.line_high


## Three dots in a bubble beside the head of whoever speaks, or his sign.
func _draw_mark() -> void:
	if not is_instance_valid(_now.speaker) or not frame.strip.is_visible_in_tree():   # with the desk gone everybody sees who it is
		return
	var head := _now.speaker.global_position + Vector3.UP * S.mark_lift
	if camera.is_position_behind(head):
		return
	var at := camera.unproject_position(head)
	if _now.speaker is Inspector:
		var over := signs.sign_of(_now.speaker as Inspector)
		if over.has_area():
			at = Vector2(over.end.x, over.position.y)
	var r := Rect2(at + Vector2(4.0, -S.mark_size.y - S.mark_tail), S.mark_size)
	if not _paper.get_rect().encloses(r) or frame.is_on_paper(r):
		return
	var y := r.end.y
	var bubble := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x + 16.0, y),
			Vector2(r.position.x + 4.0, y + S.mark_tail), Vector2(r.position.x, y)])
	_paper.draw_colored_polygon(bubble, S.paper)
	bubble.append(bubble[0])
	_paper.draw_polyline(bubble, U.ink, 2.5, true)
	for k in 3:
		_paper.draw_circle(r.get_center() + Vector2((k - 1) * 11.0, 0.0), 3.5, U.ink)
