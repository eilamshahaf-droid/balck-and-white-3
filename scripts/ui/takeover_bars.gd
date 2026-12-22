class_name TakeoverBars
extends Control
## A strip of tape over every building being taken, tied by a string to its own roof: how
## far along it is and a push pin for every Rep at the door. Under the god's hand, while
## that counts, it is edged in yellow; a scrap under it says what holds the work up.
## A building that only fills from its neighbours has just the bar, and so has the one
## farther from the hand where two would overlap.

const S: UiSettings = preload("res://data/ui.tres")

## One building's strip.
class Strip:
	var building: Node3D
	var share := 0.0
	var pins := 0
	var line := ""
	var fast := false
	var small := false    # nobody works on it: the bar alone
	var roof := Vector2.ZERO
	var folded := false   # drawn as the bar alone this time
	var near := 0.0       # how far the hand is from it


@export var districts: Districts
@export var campaigns: Campaigns
@export var hand: GodHand
@export var camera: Camera3D

var _strips: Array[Strip] = []
var _timer := 0.0
var _seen := Transform3D()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0:
		_timer = S.refresh
		_read()
		queue_redraw()
	elif not _strips.is_empty() and camera.global_transform != _seen:
		queue_redraw()


## Which buildings have a strip and what it says.
func _read() -> void:
	_strips.clear()
	for i in districts.buildings.size():
		var building := districts.buildings[i]
		if building == null or districts.is_yours(i):
			continue
		var sent := campaigns.is_sent(building)
		var share := districts.meter_of(i)
		if not sent and share < S.strip_least:
			continue
		var strip := Strip.new()
		strip.building = building
		strip.share = share
		strip.small = not sent and not districts.wants_you(i)
		if sent:
			strip.pins = campaigns.crew_at(building)
			strip.line = campaigns.stalled_on(building)
			strip.fast = strip.pins > 0 and hand.pointed_part == building
		elif districts.wants_you(i):
			strip.line = S.strip_wants_you
		_strips.append(strip)


func _draw() -> void:
	_seen = camera.global_transform
	var mouse := get_local_mouse_position()
	var shown: Array[Strip] = []
	for strip in _strips:
		if not is_instance_valid(strip.building):
			continue
		var top := strip.building.global_position \
				+ Vector3.UP * BuildingBox.size_of(strip.building).y / 2.0
		if camera.is_position_behind(top):
			continue
		strip.roof = camera.unproject_position(top)
		if not get_rect().grow(S.strip_tape.x).has_point(strip.roof):
			continue
		strip.near = strip.roof.distance_squared_to(mouse)
		shown.append(strip)
	shown.sort_custom(func(a: Strip, b: Strip) -> bool: return a.near < b.near)
	var taken: Array[Rect2] = []
	for strip in shown:
		var whole := _whole_rect(strip)
		strip.folded = strip.small or taken.any(func(r: Rect2) -> bool: return r.intersects(whole))
		if not strip.folded:
			taken.append(whole)
	# The nearest last, so it lies on top.
	for k in range(shown.size() - 1, -1, -1):
		if shown[k].folded:
			_draw_bar_alone(shown[k])
		else:
			_draw_strip(shown[k])


func _whole_rect(strip: Strip) -> Rect2:
	var r := Rect2(strip.roof - Vector2(S.strip_tape.x / 2.0, S.strip_string + S.strip_tape.y), S.strip_tape)
	if strip.fast or strip.line != "":
		r.size.y += S.scrap_height
		r.position.y -= S.scrap_height
	return r


func _draw_strip(strip: Strip) -> void:
	var whole := _whole_rect(strip)
	var tape := Rect2(whole.position, S.strip_tape)
	_draw_string(Vector2(strip.roof.x, whole.end.y), strip.roof)
	if strip.fast:
		draw_rect(tape.grow(3.0), S.yellow)
	draw_rect(Rect2(tape.position + Vector2(1, 3), tape.size), S.paper_shadow)
	draw_rect(tape, S.tape_color)
	var font := get_theme_font(&"font", &"Number")
	var middle := tape.get_center().y
	draw_string(font, Vector2(tape.position.x + 10.0, middle + 6.0), "%d%%" % floori(strip.share * 100.0),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, 18, S.ink)
	var right := tape.end.x - 10.0
	var pin := S.pin_texture.get_size() * (S.strip_pin / S.pin_texture.get_width())
	for k in mini(strip.pins, S.strip_most_pins):
		right -= pin.x
		draw_texture_rect(S.pin_texture, Rect2(Vector2(right, middle - pin.y / 2.0), pin), false)
		right -= 3.0
	var from := tape.position.x + 58.0
	_draw_bar(Rect2(from, middle - 6.0, right - 6.0 - from, 12.0), strip.share)
	var line := S.strip_fast if strip.fast else strip.line
	if line != "":
		var body := get_theme_font(&"font", &"Label")
		var wide := body.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x + 20.0
		var scrap := Rect2(strip.roof.x - wide / 2.0, tape.end.y + 1.0, wide, S.scrap_height)
		draw_rect(Rect2(scrap.position + Vector2(1, 3), scrap.size), S.paper_shadow)
		draw_rect(scrap, S.yellow if strip.fast else S.tape_color)
		draw_string(body, scrap.position + Vector2(10.0, 17.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, S.ink)


func _draw_bar_alone(strip: Strip) -> void:
	var bar := Rect2(strip.roof - Vector2(S.strip_small.x / 2.0, S.strip_string * 0.5 + S.strip_small.y),
			S.strip_small)
	_draw_string(Vector2(strip.roof.x, bar.end.y), strip.roof)
	draw_rect(bar.grow(3.0), S.tape_color)
	_draw_bar(bar, strip.share)


func _draw_bar(r: Rect2, share: float) -> void:
	draw_rect(r, S.note_paper.lightened(0.5))
	draw_rect(Rect2(r.position, Vector2(r.size.x * share, r.size.y)), S.blue)
	draw_rect(r, S.ink, false, 1.5)


## The string from a label down to a brass dot on its roof.
func _draw_string(from: Vector2, roof: Vector2) -> void:
	draw_line(from, roof, S.string_color, 2.0, true)
	draw_circle(roof, 6.0, S.ink)
	draw_circle(roof, 5.0, S.brass)
