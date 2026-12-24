class_name BlockParty
extends CanvasLayer
## A block is won: its slot in the row of blocks fills, large, and confetti falls over the city.
## The first one also gets a paper banner on two strings from the halo of its office. What is won
## while the planner is open waits until the city is back.

const S: UiSettings = preload("res://data/ui.tres")
const D: DistrictSettings = preload("res://data/districts.tres")

## One scrap of confetti.
class Scrap:
	var at := Vector2.ZERO
	var speed := Vector2.ZERO
	var turn := 0.0
	var spin := 0.0
	var color := Color.WHITE


@export var districts: Districts
@export var economy: Economy
@export var camera: Camera3D
@export var held: HeldCards
@export var campaigns: Campaigns

var _sheet := Control.new()             # the banner and the confetti
var _tape := PanelContainer.new()       # the row of blocks
var _row := BlockRow.new(S.party_row_tall)
var _fell := Label.new()                # how the block came over, under the row
var _row_left := 0.0
var _banner_block := -1                 # the block whose banner hangs or waits
var _banner_left := 0.0
var _banner_line := ""
var _scraps: Array[Scrap] = []
var _waiting := 0                       # scraps to throw once the city is back
var _was_free := true


func _ready() -> void:
	_sheet.theme = preload("res://data/ui_theme.tres")
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)
	_tape.theme_type_variation = &"TapeStrip"
	_tape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tape.visible = false
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tape.add_child(lines)
	_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_fell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(_row)
	lines.add_child(_fell)
	_sheet.add_child(_tape)
	districts.block_changed.connect(_on_block_changed)
	set_process(false)


## Is a block being celebrated: questions wait.
func is_on() -> bool:
	return _row_left > 0.0 or _banner_block >= 0


func _on_block_changed(block: int, state: Districts.State) -> void:
	if FloatingNote.quiet or not state in [Districts.State.TAKEN, Districts.State.FREE]:
		return
	_was_free = state == Districts.State.FREE
	var won := districts.settled_count()
	var free := districts.freed_count()
	_row.newest_free = _was_free
	_row.show_blocks(free, won - free)
	_fell.text = S.party_fell_free if _was_free \
			else S.party_fell_taken % S.party_reps[clampi(campaigns.last_crew, 0, S.party_reps.size() - 1)]
	_fell.visible = won > 1   # the banner says it
	_row.arrival = 0.0
	_row_left = S.party_row_seconds
	_waiting = S.party_scraps_later
	if won == 1:
		_banner_block = block
		_banner_line = _fell.text
		_banner_left = S.party_banner_seconds
		_waiting = S.party_scraps
	set_process(true)


## Put it all away: something greater happens (Farewell).
func clear() -> void:
	_row_left = 0.0
	_tape.visible = false
	_banner_block = -1
	_waiting = 0
	_scraps.clear()


## The district is won (Farewell).
func throw_confetti(count: int, free: bool) -> void:
	_was_free = free
	_waiting = count
	set_process(true)


func _process(delta: float) -> void:
	_sheet.visible = not held.is_falling()   # what the block held has the word first
	if not _sheet.visible:
		return
	if economy.in_city:   # over the planner it would lie on the roof that is being planned
		if _row.arrival == 0.0 and _row_left > 0.0:
			create_tween().tween_property(_row, ^"arrival", 1.0, S.party_fall_seconds) \
					.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			_row.arrival = 0.001
		_row_left -= delta
	_tape.visible = _row_left > 0.0 and economy.in_city
	if _tape.visible:
		_tape.reset_size()
		_tape.position = Vector2((_sheet.size.x - _tape.size.x) / 2.0, S.party_row_top)
	if economy.in_city:
		if _waiting > 0:
			_throw(_waiting)
			_waiting = 0
		if _banner_block >= 0:
			_banner_left -= delta
			if _banner_left <= 0.0:
				_banner_block = -1
		_fall(delta)
	_sheet.queue_redraw()
	set_process(_row_left > 0.0 or _waiting > 0 or _banner_block >= 0 or not _scraps.is_empty())


func _throw(count: int) -> void:
	for k in count:
		var scrap := Scrap.new()
		scrap.at = Vector2(randf() * _sheet.size.x, -randf() * _sheet.size.y * 0.8)
		scrap.speed = Vector2(randf_range(-40.0, 40.0), randf_range(S.party_fall.x, S.party_fall.y))
		scrap.turn = randf() * TAU
		scrap.spin = randf_range(-4.0, 4.0)
		scrap.color = S.scrap_color(k, _was_free)
		_scraps.append(scrap)


func _fall(delta: float) -> void:
	for k in range(_scraps.size() - 1, -1, -1):
		var scrap := _scraps[k]
		scrap.at += scrap.speed * delta
		scrap.turn += scrap.spin * delta
		if scrap.at.y > _sheet.size.y + S.party_scrap.x:
			_scraps.remove_at(k)


func _draw_sheet() -> void:
	if not economy.in_city:
		return
	for scrap in _scraps:
		_sheet.draw_set_transform(scrap.at, scrap.turn)
		_sheet.draw_rect(Rect2(-S.party_scrap / 2.0, S.party_scrap), scrap.color)
	_sheet.draw_set_transform(Vector2.ZERO)
	if _banner_block >= 0:
		_draw_banner()


## Hung from the halo, or as near to it as the screen allows.
func _draw_banner() -> void:
	var office := districts.buildings[districts.office_of(_banner_block)]
	var halo := office.global_position + Vector3.UP * (BuildingBox.size_of(office).y / 2.0 + D.halo_lift)
	var ring := camera.unproject_position(halo)
	if camera.is_position_behind(halo):
		ring = Vector2(_sheet.size.x / 2.0, 0.0)
	var box := S.party_banner
	var mid := (ring + Vector2(0.0, S.party_string + box.y / 2.0)).clamp(
			box * 0.6 + Vector2(0.0, _tape.get_rect().end.y if _tape.visible else S.party_row_top), _sheet.size - box * 0.6)
	var tilt := deg_to_rad(S.party_tilt_degrees)
	for side: float in [-1.0, 1.0]:
		_sheet.draw_line(ring + Vector2(side * S.party_halo_wide / 2.0, 0.0),
				mid + Vector2(side * box.x * 0.42, -box.y / 2.0).rotated(tilt), S.note_paper, 3.0, true)
	_sheet.draw_set_transform(mid, tilt)
	Ink.paper(_sheet, Rect2(-box / 2.0, box), S.note_paper, S.ink)
	var state := districts.state_of(_banner_block)
	var title := (S.party_free if state == Districts.State.FREE else S.party_taken) \
			% districts.block_name(_banner_block)
	_centred(title, &"Heading", 36, -4.0)
	_centred(_banner_line, &"Label", 20, 32.0)
	_sheet.draw_set_transform(Vector2.ZERO)


func _centred(text: String, face: StringName, px: int, y: float) -> void:
	var font := _sheet.get_theme_font(&"font", face)
	var fits := px
	while font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fits).x > S.party_banner.x - 24.0:
		fits -= 1
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fits).x
	_sheet.draw_string(font, Vector2(-wide / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fits, S.ink)
