class_name DistrictFile
extends Control
## Bottom right, the district's file: how far it is to being yours, by either way to win.
## Folded, its usual state, it is one manila tab with the nearer way and what that still
## needs. Open: a box for each key building, ticked for yours, a bar of the people, with
## dashed lines where each way wins, and what each still needs. It opens by itself for a
## while when a key building or another tenth of the people is won, and on a click.

const S: UiSettings = preload("res://data/ui.tres")
const D: DistrictSettings = preload("res://data/districts.tres")
const PAD := 32.0         # from the folder's edge to the writing
const BOX := 30.0
const BOX_PITCH := 36.0   # less when there are too many key buildings for the sheet
const GRID := 14.0

@export var districts: Districts
@export var followers: Followers
@export var progress: DistrictProgress
@export var rig: GodCamera

var _district := -1
var _held := 0
var _all := 0
var _people := 0.0
var _open := false
var _asked := false       # opened by a click: stays until the next
var _open_for := 0.0
var _rise := 1.0          # 0 to 1: how far it has come up since it was folded or opened
var _hot := false
var _timer := 0.0


func _ready() -> void:
	clip_contents = true
	set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_set_open(false)
	mouse_entered.connect(_set_hot.bind(true))
	mouse_exited.connect(_set_hot.bind(false))


func _process(delta: float) -> void:
	if _rise < 1.0:
		_rise = minf(_rise + delta / S.file_seconds, 1.0)
		queue_redraw()
	if _open and not _asked and not _hot:
		_open_for -= delta
		if _open_for <= 0.0:
			_set_open(false)
	_timer -= delta
	if _timer <= 0.0 and not districts.buildings.is_empty():
		_timer = S.refresh
		_look()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_asked = not _open
		_set_open(not _open)
		accept_event()


func _look() -> void:
	var d := districts.district_at(rig.target_pivot)
	var all := 0
	for k in districts.keys:
		all += int(districts.district_of(k) == d)
	var held := roundi(districts.key_share(d) * all)
	var people := followers.people_share(d)
	if d == _district and held == _held and all == _all and is_equal_approx(people, _people):
		return
	var gained := held > _held or floori(people * 10.0) > floori(_people * 10.0)
	if gained and d == _district and not _open:
		_open_for = S.collapse_seconds
		_set_open(true)
	_district = d
	_held = held
	_all = all
	_people = people
	queue_redraw()


func _set_open(on: bool) -> void:
	_open = on
	_asked = _asked and on
	_rise = 0.0
	var tall := S.file_open_height if on else S.file_tab.y
	offset_left = -S.file_margin.x - S.file_tab.x
	offset_right = -S.file_margin.x
	offset_top = -S.file_margin.y - tall
	offset_bottom = -S.file_margin.y
	queue_redraw()


func _set_hot(on: bool) -> void:
	_hot = on
	queue_redraw()


## Key buildings a way with this share of them takes in all.
func _goal(share: float) -> int:
	return ceili(share * _all - 0.001)


## What a way to win still needs: "1 key, 19%"; "" when nothing.
func _needs(key_share: float, people_share: float, of_people := "") -> String:
	var parts := PackedStringArray()
	var keys := _goal(key_share) - _held
	if keys > 0:
		parts.append("%d key%s" % [keys, "" if keys == 1 else "s"])
	if _people < people_share:
		parts.append("%d%%%s" % [maxi(roundi(people_share * 100.0) - _percent(), 1), of_people])
	return ", ".join(parts)


func _percent() -> int:
	return floori(_people * 100.0)


# --- Drawing ---

func _draw() -> void:
	if _district < 0:
		return
	draw_set_transform(Vector2(0.0, (1.0 - ease(_rise, 0.4)) * size.y))
	var yours := districts.is_controlled(_district)
	if _open:
		_draw_open(yours)
	else:
		_draw_folded(yours)


func _draw_folded(yours: bool) -> void:
	_kraft(Rect2(Vector2.ZERO, size))
	var title := districts.district_name(_district).to_upper()
	_write(Vector2(18.0, 30.0), title, &"FormHeader", 18)
	if yours:
		_draw_yours(size.x - 18.0, 30.0)
		return
	var free := progress.freedom(_district) > progress.control(_district)
	_right(size.x - 18.0, 30.0, S.file_needs % ([S.file_freedom,
			_needs(D.key_part_share, D.control_share)] if free
			else [S.file_control, _needs(D.key_win_share, 0.0)]))


func _draw_open(yours: bool) -> void:
	var title := "FILE · " + districts.district_name(_district).to_upper()
	var wide := _width(title, &"FormHeader", 16) + 32.0
	var top := size.y - (S.file_open_height - 31.0)
	var tab := wide + (_width(S.file_won, &"Label", 18) + 50.0 if yours else 0.0)
	_kraft(Rect2(18.0, 0.0, tab, top + 6.0))
	_write(Vector2(34.0, 21.0), title, &"FormHeader", 16)
	if yours:
		_draw_yours(tab + 10.0, 22.0)
	_kraft(Rect2(0.0, top, size.x, size.y - top))
	var sheet := Rect2(16.0, top + 16.0, size.x - 32.0, size.y - top - 30.0)
	draw_rect(sheet, S.squared_paper)
	for i in range(1, ceili(sheet.size.x / GRID)):
		var x := sheet.position.x + i * GRID
		draw_line(Vector2(x, sheet.position.y), Vector2(x, sheet.end.y), S.squared_line, 1.0)
	for i in range(1, ceili(sheet.size.y / GRID)):
		var y := sheet.position.y + i * GRID
		draw_line(Vector2(sheet.position.x, y), Vector2(sheet.end.x, y), S.squared_line, 1.0)
	_draw_keys(top)
	_draw_people(top)
	var right := size.x - PAD
	draw_line(Vector2(PAD, top + 208.0), Vector2(right, top + 208.0), S.ink, 2.0)
	var ways := [[S.file_control, _needs(D.key_win_share, 0.0)],
			[S.file_freedom, _needs(D.key_part_share, D.control_share, " of people")]]
	for i in 2:
		var y := top + 240.0 + 39.0 * i
		var needs: String = ways[i][1]
		_write(Vector2(PAD, y), String(ways[i][0]).to_upper(), &"Heading", 21)
		_right(right, y, "needs " + needs if needs != "" else S.file_met)


func _draw_keys(top: float) -> void:
	_write(Vector2(PAD, top + 45.0), S.file_keys, &"Label", 18)
	_right(size.x - PAD, top + 45.0, S.file_keys_held % [_held, _all])
	var pitch := minf(BOX_PITCH, (size.x - PAD * 2.0) / maxi(_all, 1))
	for i in _all:
		var box := Rect2(PAD + pitch * i, top + 59.0, minf(BOX, pitch - 4.0), BOX)
		draw_rect(box, S.won_paper)
		draw_rect(box, S.ink, false, 2.0)
		if i < _held:
			draw_polyline([box.position + Vector2(2.0, 13.0), box.position + Vector2(11.0, 25.0),
					box.position + Vector2(27.0, 5.0)], S.blue, 5.0, true)
	for way: Array in [[S.file_freedom, D.key_part_share], [S.file_control, D.key_win_share]]:
		var goal := _goal(way[1])
		var x := PAD + pitch * goal - (pitch - BOX) / 2.0
		_draw_goal(x, top + 55.0, top + 101.0, "%s: %d" % [way[0], goal])


func _draw_people(top: float) -> void:
	_write(Vector2(PAD, top + 138.0), S.file_people, &"Label", 18)
	_right(size.x - PAD, top + 138.0, "%d%%" % _percent())
	var bar := Rect2(PAD, top + 151.0, size.x - PAD * 2.0, 22.0)
	draw_rect(bar, S.won_paper)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * minf(_people, 1.0), bar.size.y)), S.blue)
	draw_rect(bar, S.ink, false, 2.0)
	_draw_goal(bar.position.x + bar.size.x * D.control_share, top + 147.0, top + 183.0,
			"%s: %d%%" % [S.file_freedom, roundi(D.control_share * 100.0)])


## A dashed line where a way to win is reached, its name under it.
func _draw_goal(x: float, from: float, to: float, text: String) -> void:
	draw_dashed_line(Vector2(x, from), Vector2(x, to), S.ink, 3.0, 6.0)
	_write(Vector2(x - _width(text, &"Label", 16) / 2.0, to + 13.0), text, &"Label", 16)


## "yours" and the gold seal, ending at `right`.
func _draw_yours(right: float, y: float) -> void:
	var seal := S.seal_texture
	var star := Rect2(0.0, 0.0, seal.get_width(), seal.get_height() * 0.8)
	var tall := 30.0
	var wide := tall * star.size.x / star.size.y
	draw_texture_rect_region(seal, Rect2(right - wide, y - 21.0, wide, tall), star)
	_right(right - wide - 4.0, y, S.file_won)


func _kraft(r: Rect2) -> void:
	draw_texture_rect(S.kraft_texture, r, true, S.kraft_tint)
	draw_rect(r.grow(-0.75), S.yellow if _hot else S.kraft_edge, false, 3.0 if _hot else 1.5)


func _width(text: String, face: StringName, px: int) -> float:
	return get_theme_font(&"font", face).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px).x


func _right(x: float, y: float, text: String) -> void:
	_write(Vector2(x - _width(text, &"Label", 18), y), text, &"Label", 18)


func _write(at: Vector2, text: String, face: StringName, px: int) -> void:
	draw_string(get_theme_font(&"font", face), at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, px, S.ink)
