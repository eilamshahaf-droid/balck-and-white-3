class_name ActionTags
extends Control
## The god's choices as kraft paper tags hanging in a column on an arc beside the glove's
## fingertip (the UI brief, in place of the round wheel). Each action keeps its own
## place in the column on every building (`UiSettings.tag_slots`), so the hand learns
## where +Floors is; the column goes to the side with open screen and stays on screen.
## The hand points at a tag, which grows and turns yellow; with the button held the nearest
## one will do, and once the tags stay (`stay`) only the one under the mouse. A tag that
## can't be had is a grey card and says what it needs. Until a tag has been chosen once, a
## glove slides from the fingertip to the first one, to show what to do.
##
## Items: {"id": StringName, "label": String (two lines at most), "color": Color, optional
## "note": String (IconText), "effect": String (a line more), "enabled": bool, "pale": bool
## (it can be had, but isn't the one to pick), "main": bool (it is: yellow), "shape": RoomKind (drawn before the note), "bar":
## float (0 to 1, how far along what it waits for is), "on": StringName (it is a small tag that hangs on the one
## with that id, with only its label)}.

const S: UiSettings = preload("res://data/ui.tres")
const H: HandSettings = preload("res://data/hand_settings.tres")
const THEME: Theme = preload("res://data/ui_theme.tres")
const LABEL_SIZE := 20
const NOTE_SIZE := 16
const LEADING := 1.12   # a line's height for its letters'
const TORN := 14.0        # of a tag's height, its edges
const SHAPE_CHIP := 8.0

var items: Array[Dictionary] = []
var center := Vector2.ZERO
var highlighted := -1

var _spots: Array[Vector2] = []   # per item, its tag's middle on screen
var _left := false
var _stays := false    # the button came up over none of them: a click picks
var _learnt := false   # a tag was chosen once
var _slide := 0.0      # seconds the button has been held with the glove showing how
var _kept := -1        # the tag that was just chosen, alone; -1 for none
var _ticked := false   # it is done; or it still waits for its price, and shakes
var _since := 0.0      # seconds it has been kept


func _ready() -> void:
	theme = THEME
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)


func open(at: Vector2, p_items: Array[Dictionary]) -> void:
	center = at
	items = p_items
	# Cover the whole screen, so the drawing is never culled as off-rect.
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	_lay_out()
	highlighted = -1
	_kept = -1
	_stays = false
	_slide = 0.0
	visible = true
	set_process(true)
	queue_redraw()


## The same tags with what they say now.
func renew(p_items: Array[Dictionary]) -> void:
	if p_items.size() != items.size():
		return   # a tag more or less would move the others under the hand
	for k in items.size():
		if p_items[k].id != items[k].id:
			return
	items = p_items
	queue_redraw()


## The button came up beside the tags: they wait for a click.
func stay() -> void:
	_stays = true


## Closed, but the tag that was pointed at stays a while: with a tick, or shaking its head.
func keep(ticked: bool) -> void:
	_kept = highlighted
	_ticked = ticked
	_since = 0.0
	visible = true
	set_process(true)


## Is only the tag that was chosen left.
func is_kept() -> bool:
	return visible and _kept >= 0


## Is `at` on it.
func is_on_kept(at: Vector2) -> bool:
	return is_kept() and _rect_of(_kept).has_point(at)


## Where tag `i` lies.
func _rect_of(i: int) -> Rect2:
	var room := S.tag_small if items[i].has("on") else S.tag_size
	return Rect2(_spots[i] - room / 2.0, room)


## Why the tag pointed at can't be had; "" when it can, or when none is pointed at.
func refusal() -> String:
	if highlighted < 0 or items[highlighted].get("enabled", true):
		return ""
	return items[highlighted].get("note", "")


## The id of the tag pointed at, whether it can be had or not.
func wanted() -> StringName:
	return items[highlighted].id if highlighted >= 0 else &""


## Close the tags and return the chosen id (&"" for none).
func close() -> StringName:
	visible = false
	set_process(false)
	if highlighted < 0 or not items[highlighted].get("enabled", true):
		return &""
	_learnt = true
	return items[highlighted].id


func _process(delta: float) -> void:
	if _kept >= 0:
		_since += delta
		if _since > S.tag_used_seconds:
			visible = false
			set_process(false)
		queue_redraw()
		return
	if not _learnt:
		_slide += delta
		queue_redraw()
	point_at(get_viewport().get_mouse_position())


## Light the tag nearest `screen_pos`, or once they stay the one it is on.
func point_at(screen_pos: Vector2) -> void:
	var pick := -1
	for i in items.size():   # a small one lies on top of the other
		if (_stays or items[i].has("on")) and _rect_of(i).has_point(screen_pos) and (pick < 0 or items[i].has("on")):
			pick = i
	if pick < 0 and not _stays and screen_pos.distance_to(center) > H.wheel_dead_zone_px:
		var best := S.tag_size.x * 0.6
		for i in items.size():
			if items[i].has("on"):
				continue
			var gap := screen_pos.distance_to(_spots[i])
			if gap < best:
				best = gap
				pick = i
	if pick != highlighted:
		highlighted = pick
		queue_redraw()


## Is one of them over `r`.
func covers(r: Rect2) -> bool:
	return range(_spots.size()).any(func(i: int) -> bool: return _rect_of(i).intersects(r))


## Each item's tag: its slot in the column, from the top down, on the arc to the right, or to
## the left where they wouldn't fit there whole, the column moved up or down to stay on screen.
func _lay_out() -> void:
	var wide := S.tag_size.x * 0.5 * S.tag_grow
	if items.any(func(item: Dictionary) -> bool: return item.has("on")):
		wide = maxf(wide, S.tag_small_at.x + S.tag_small.x / 2.0)
	_left = center.x + S.tag_arc_radius + S.tag_size.x * 0.35 + wide > size.x - S.frame_edge
	var used := {}
	for item in items:
		if S.tag_slots.has(item.id):
			used[int(S.tag_slots[item.id])] = true
	var next := 0
	var slots: Array[int] = []
	var last := 0
	for item in items:
		if item.has("on"):
			slots.append(-1)
			continue
		var slot := -1
		if S.tag_slots.has(item.id):
			slot = int(S.tag_slots[item.id])
		else:
			while used.has(next):
				next += 1
			slot = next
			used[slot] = true
		slots.append(slot)
		last = maxi(last, slot)
	var top := center.y - last * S.tag_spacing / 2.0
	var margin := S.frame_top + S.tag_size.y / 2.0
	top = clampf(top, margin, maxf(margin, size.y - margin - last * S.tag_spacing))
	_spots.clear()
	for slot in slots:
		if slot < 0:
			_spots.append(Vector2.ZERO)
			continue
		var y := top + slot * S.tag_spacing
		var dy := clampf(y - center.y, -S.tag_arc_radius, S.tag_arc_radius)
		var dx := sqrt(S.tag_arc_radius * S.tag_arc_radius - dy * dy) + S.tag_size.x * 0.35
		_spots.append(Vector2(center.x + (-dx if _left else dx), y))
	for i in items.size():
		if items[i].has("on"):
			var under := items.find_custom(func(item: Dictionary) -> bool: return item.id == items[i].on)
			_spots[i] = _spots[under] + S.tag_small_at * Vector2(-1.0 if _left else 1.0, 1.0)


func _draw() -> void:
	var tag_size := S.tag_size
	var paper: Texture2D = S.tag_texture
	var side := -1.0 if _left else 1.0
	for i in items.size():
		if _kept >= 0 and i != _kept:
			continue
		var item: Dictionary = items[i]
		if item.has("on"):
			_draw_small(i)
			continue
		var enabled: bool = item.get("enabled", true)
		var mid := _spots[i]
		if i == _kept and not _ticked:
			mid.x += EarlyClick.shake(_since)
		var grow := S.tag_grow if i == highlighted else 1.0
		# The hole faces the fingertip: on the left the tag hangs the other way round.
		var hole := mid - Vector2(tag_size.x * 0.42 * side, 0.0) * grow
		draw_line(center + (hole - center).normalized() * H.wheel_dead_zone_px * 0.6, hole,
				S.ink.lightened(0.3), 1.5, true)
		var tilt := deg_to_rad(S.tag_tilt_degrees) * clampf((mid.y - center.y) / S.tag_arc_radius,
				-1.0, 1.0) * side
		draw_set_transform(mid, tilt, Vector2(side * grow, grow))
		var pale: bool = not enabled or item.get("pale", false)
		draw_texture_rect(paper, Rect2(-tag_size / 2.0, tag_size), false, S.tag_pale if pale
				else (S.tag_hot if i == highlighted or item.get("main", false) else Color.WHITE))
		draw_set_transform(mid, tilt, Vector2.ONE * grow)
		_write(item, -tag_size.x * (0.46 if _left else 0.29), tag_size.x * 0.73, S.tag_pale_ink if pale else S.ink)
		if item.has("bar"):
			var bar := Rect2(-tag_size.x * (0.46 if _left else 0.29), tag_size.y / 2.0 - S.tag_bar - 5.0,
					tag_size.x * 0.73, S.tag_bar)
			draw_rect(bar, S.tag_pale_ink.lightened(0.3))
			draw_rect(Rect2(bar.position, bar.size * Vector2(clampf(item.bar, 0.0, 1.0), 1.0)), S.ink)
		if i == _kept and _ticked:
			var foot := Vector2(tag_size.x * (0.36 if side > 0.0 else 0.2), S.tag_tick * 0.4)
			draw_polyline(PackedVector2Array([foot + Vector2(-0.45, -0.4) * S.tag_tick, foot,
					foot + Vector2(0.7, -1.0) * S.tag_tick]), S.blue, 6.0, true)
		draw_set_transform(Vector2.ZERO)
	if not _learnt and _kept < 0 and highlighted < 0 and not _spots.is_empty():
		var far := smoothstep(0.0, 0.8, fmod(_slide / S.teach_seconds, 1.0))
		var tip := center.lerp(_spots[0], far)
		draw_texture_rect(S.glove_texture, Rect2(tip - Vector2(S.teach_size.x * 0.45, 0.0), S.teach_size), false,
				Color(1.0, 1.0, 1.0, 1.0 - smoothstep(0.85, 1.0, fmod(_slide / S.teach_seconds, 1.0))))


## The small tag of item `i`, over the corner of the one it hangs on.
func _draw_small(i: int) -> void:
	var r := _rect_of(i)
	r = Ink.button(self, r, S.yellow if i == highlighted else S.help_kraft, i == highlighted)
	draw_string(get_theme_font(&"font", &"Label"), Vector2(r.position.x, r.get_center().y + 6.0), items[i].label,
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, S.ink)
	if i == _kept and _ticked:
		draw_polyline(PackedVector2Array([Vector2(r.end.x - 24.0, r.get_center().y), Vector2(r.end.x - 17.0, r.get_center().y + 8.0),
				Vector2(r.end.x - 5.0, r.get_center().y - 12.0)]), S.blue, 5.0, true)


## The words of `item` from `x` on, `wide` across at most, their middle in the tag's; its
## name in the color `title`.
func _write(item: Dictionary, x: float, wide: float, title: Color) -> void:
	var head := get_theme_font(&"font", &"Heading")
	var body := get_theme_font(&"font", &"Label")
	var labels: PackedStringArray = (item.label as String).split("\n")
	var notes := PackedStringArray()
	for key: String in ["note", "effect"]:
		if item.get(key, "") != "":
			notes.append_array((item[key] as String).split("\n"))
	var letters := labels.size() * LABEL_SIZE + notes.size() * NOTE_SIZE
	var leading := minf(LEADING, (S.tag_size.y - TORN) / letters)
	var tall := letters * leading
	var y := -tall / 2.0
	for line in labels:
		y += LABEL_SIZE * leading
		draw_string(head, Vector2(x, y - 4.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				_fitting(head, line, LABEL_SIZE, wide), title)
	for k in notes.size():
		y += NOTE_SIZE * leading
		var from := x
		if k == 0 and item.has("shape"):
			from += _draw_shape(item.shape, Vector2(x, y - 1.0)) + 6.0
		IconText.draw(self, Vector2(from, y - 2.0), notes[k], body,
				_fitting(body, notes[k], NOTE_SIZE, wide - from + x), S.ink)


## The size `line` is written in: `px`, or what fits `wide`.
func _fitting(font: Font, line: String, px: int, wide: float) -> int:
	while px > S.tag_min_font and IconText.width(line, font, px) > wide:
		px -= 1
	return px


## The shape of `kind`, small, standing on `at`; returns how wide it is.
func _draw_shape(kind: RoomKind, at: Vector2) -> float:
	var wide := 0.0
	for c in kind.cells:
		var cell := Rect2(at + Vector2(c.x, -c.y - 1) * SHAPE_CHIP, Vector2.ONE * SHAPE_CHIP)
		draw_rect(cell, kind.color)
		draw_rect(cell, S.ink, false, 1.2)
		wide = maxf(wide, cell.end.x - at.x)
	return wide
