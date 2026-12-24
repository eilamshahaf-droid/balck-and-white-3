class_name LoadingScreen
extends CanvasLayer
## City Hall's card while a scene is made ready: "Processing...", twelve boxes and a tip
## from the Secretary. The boxes are honest: the first ones are what the browser still fetches
## (HeadStart), then the files the scene needs, loaded one after another, then the scene built, then its first pictures drawn. The web
## build has no threads, so the loading itself is cut into pieces between frames.

const THEME: Theme = preload("res://data/ui_theme.tres")
const LAYER := 100
const BOXES := 12
const LAST := 2   # boxes left for building the scene and drawing it
const FETCHED := 5   # and at the front for what is fetched, when it isn't here yet
## Whatever goes on building itself over the scene's first frames is in this group until it
## is done, and the card stays up that long.
const STILL_BUILDING := &"still_building"

var _s: TitleSettings = load("res://data/title.tres")
var _path := ""
var _slide := 0.0   # seconds it takes to come in from the right
var _ticks := 0
var _desk := Control.new()
var _row := Control.new()
var _time: Label
var _road: RoadCard   # between two districts, in place of the card
var _files: Array[Resource] = []   # held until the scene holds them


## Go to the scene at `path`, on the `road` there when something comes along to it, with the card up until it has been drawn; it comes in from the right in
## `slide` seconds.
static func go(tree: SceneTree, path: String, slide := 0.0, road: RoadCard = null) -> void:
	var screen := LoadingScreen.new()
	screen._road = road
	screen._path = path
	screen._slide = slide
	tree.root.add_child.call_deferred(screen)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = LAYER
	_build()
	_run()


func _run() -> void:
	var tree := get_tree()
	if _slide > 0.0:   # before anything is loaded, which would hold it up
		_desk.position.x = _desk.size.x
		var comes := create_tween()
		comes.tween_property(_desk, ^"position:x", 0.0, _slide).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
		await comes.finished
	await _drawn(2)
	var fetched := 0
	while HeadStart.is_waiting(tree):
		fetched = FETCHED
		_time.text = _s.loading_fetches % roundi(HeadStart.share(tree) * 100.0)
		_tick(floori(HeadStart.share(tree) * FETCHED))
		await _drawn(1)
	_time.text = _s.loading_time
	HeadStart.leave_it(tree)
	var needed := files_of(_path)
	var since := Time.get_ticks_msec()
	for i in needed.size():
		_files.append(load(needed[i]))
		_tick(fetched + floori(float((BOXES - LAST - fetched) * (i + 1)) / needed.size()))
		if Time.get_ticks_msec() - since >= _s.loading_slice:
			await _drawn(1)
			since = Time.get_ticks_msec()
	await _drawn(1)
	var before := tree.current_scene
	# Nobody sees the scene behind the card: it is drawn once it stands.
	tree.root.disable_3d = true
	tree.change_scene_to_file(_path)
	while tree.current_scene == null or tree.current_scene == before:
		await tree.process_frame
	while tree.get_first_node_in_group(STILL_BUILDING):
		await tree.process_frame
	tree.root.disable_3d = false
	_tick(BOXES - 1)
	await _drawn(1)
	var warm_up: WarmUp = tree.get_first_node_in_group(WarmUp.GROUP)
	if warm_up:
		warm_up.begin()
	await _drawn(_s.loading_frames)
	if warm_up:
		warm_up.queue_free()
	_tick(BOXES)
	await _drawn(1)
	while _road and not _road.is_there():
		await _drawn(1)
	var fade := create_tween()
	fade.tween_property(_desk, ^"modulate:a", 0.0, _s.loading_fade)
	fade.tween_callback(queue_free)


## What the scene at `path` needs, in the order it names it.
static func files_of(path: String) -> PackedStringArray:
	var files := PackedStringArray()
	for needed in ResourceLoader.get_dependencies(path):
		# "uid://...::type::res://...", or the path alone.
		files.append(needed.get_slice("::", 2) if needed.contains("::") else needed)
	return files


## Wait for `frames` pictures.
func _drawn(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _tick(count: int) -> void:
	if count != _ticks:
		_ticks = count
		if _road:
			_road.share = float(count) / BOXES
		_row.queue_redraw()


func _build() -> void:
	_desk.theme = THEME
	_desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_desk)
	var behind := TextureRect.new()
	behind.texture = _s.loading_backdrop
	behind.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	behind.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	behind.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desk.add_child(behind)
	if _road:
		_desk.add_child(_road)
		_road.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	var card := Control.new()
	card.visible = _road == null
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -_s.loading_card.x / 2.0
	card.offset_top = -_s.loading_card.y / 2.0 - _s.loading_lift
	card.offset_right = card.offset_left + _s.loading_card.x
	card.offset_bottom = card.offset_top + _s.loading_card.y
	card.pivot_offset = _s.loading_card / 2.0
	card.rotation_degrees = _s.board_tilt
	card.draw.connect(_draw_card.bind(card))
	_desk.add_child(card)
	var left := _s.loading_margin
	_label(card, _s.loading_header, &"FormHeader", Vector2(left, 16.0))
	_label(card, _s.loading_title, &"SheetTitle", Vector2(left, 74.0))
	_row.position = Vector2(left, 158.0)
	_row.draw.connect(_draw_boxes)
	card.add_child(_row)
	_label(card, _s.loading_from, &"FormHeader", Vector2(left, 228.0))
	var tip := _label(card, "", &"FormText", Vector2(left, 252.0))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size.x = _s.loading_card.x - left - 40.0
	tip.text = _s.loading_tips[randi() % _s.loading_tips.size()]
	_time = _label(card, _s.loading_time, &"FormHint", Vector2(left, _s.loading_card.y - 42.0))
	_time.size.x = _s.loading_card.x - left - 40.0
	_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _label(parent: Control, text: String, look: StringName, at: Vector2) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = look
	label.position = at
	parent.add_child(label)
	return label


func _draw_card(card: Control) -> void:
	for k in 4:
		card.draw_rect(Rect2(Vector2(4.0, 6.0 + 4.0 * k), card.size), Color(0.0, 0.0, 0.0, 0.12))
	card.draw_rect(Rect2(Vector2.ZERO, card.size), _s.loading_paper)
	card.draw_line(Vector2(0.0, 51.0), Vector2(card.size.x, 51.0), _s.loading_rule, 2.0, true)


func _draw_boxes() -> void:
	var side := _s.loading_box
	for i in BOXES:
		var box := Rect2(i * (side + 10.0), 0.0, side, side)
		_row.draw_rect(box, _s.box_color)
		_row.draw_rect(box, _s.ink, false, 2.5, true)
		if i < _ticks:
			var points := PackedVector2Array()
			for p: Vector2 in FormRow.TICK:
				points.append(box.position + p * side)
			_row.draw_polyline(points, _s.blue_pen, 5.0, true)
