extends Node
## Drives the room designer headless: furniture is put in, stacks on a surface, turns,
## undoes, survives a save and a reload in format 1, takes grid squares without overlap, offers the
## Artist's pieces, and the 3D view builds. Prints ROOM DESIGNER TEST: PASS or FAILED; with --shot=<path> it leaves the
## view up for a screenshot instead of quitting.

const SCENE := preload("res://scenes/room_designer.tscn")

var _failed := 0
var _designer: RoomDesigner


func _ready() -> void:
	_designer = SCENE.instantiate()
	add_child(_designer)
	await get_tree().process_frame
	var d := _designer
	d.settings.store_path = "user://room_designs_test.json"
	d.store = DesignStore.new(d.settings)
	d._choose_kind(_index_of(&"desks"))
	d._clear()
	d.design.paper = &""   # the room ships papered
	d.design.ground = &""
	var desk := _put(&"desk", 0, 0, 2.0)
	_check(desk.y == 0.0, "a desk stands on the floor")
	var screen := _put(&"computerScreen", 0, 0, 2.0)
	_check(is_equal_approx(screen.y, d.catalog.size_of(desk).y), "a screen put on the desk rests on its top")
	var lamp := _put(&"lampWall", 0, 1, 1.0)
	_check(lamp.manual and lamp.y > 1.0 and lamp.z < 0.0, "a wall lamp hangs on the back wall")
	d.selected = desk
	d._turn()
	_check(desk.rot == 1, "R turns the picked item")
	d._undo_last()
	_check(d.design.items.size() == 3 and d.design.items[0].rot == 0, "undo puts it back")
	var file := d.design.to_dict(d.kind, d.settings)
	_check(int(file["format"]) == 1 and (file["items"] as Array).size() == 3 \
			and (file["cells"] as Array).size() == d.kind.cells.size(), "the room's file is format 1")
	var item: Dictionary = (file["items"] as Array)[2]
	_check((item["cell"] as Array)[1] == 1 and is_equal_approx(float(item["x"]), 1.0),
			"an item's place is stored per cell")
	var back := RoomDesign.from_dict(JSON.parse_string(JSON.stringify(file)), d.settings)
	_check(back.items.size() == 3 and absf(back.items[1].y - screen.y) < 0.002 \
			and back.items[2].row == 1, "and reads back the same")
	var again := DesignStore.new(d.settings).design_of(d.kind)
	_check(again.items.size() == 3, "the designer keeps the room between visits")
	_check_old_file(file)
	await get_tree().process_frame
	_check(d._preview._nodes.size() == 3, "the 3D view builds the furniture")
	var drawn := d._preview._nodes[d.design.items[0]] as Node3D
	_check(is_equal_approx(drawn.scale.x, d.catalog.scale_of(&"desk")),
			"furniture is drawn %.1f times its size" % d.catalog.scale_of(&"desk"))
	_check(is_equal_approx(d._preview._snap(1.13), 1.25) and is_equal_approx(d._preview._snap(-0.6), -0.5),
			"small things snap to a %.2f m grid" % d.settings.snap)
	_check_placement()
	var missing := PackedStringArray()
	for m in d.settings.artist_models + d.settings.retired_models:
		if d.catalog.scene(m) == null or d.catalog.icon(m) == null:
			missing.append(m)
	_check(missing.is_empty() and d.catalog.models_in("all", "counter").size() == 6,
			"the Artist's pieces are on offer beside Kenney's %s" % missing)
	_check(d.catalog.models_in("all", "till").has(&"counter_register") \
			and not d.catalog.models_in("all", "").has(&"sofa_two"),
			"search finds a piece by its name on screen; a retired piece is not offered")
	_check(d.catalog.is_surface(&"counter_register") and d.catalog.is_surface(&"display_case") \
			and d.catalog.wall_height(&"picture_landscape") > 1.0 \
			and d.catalog.wall_height(&"wall_clock") > 1.0,
			"counters and display cases take things on top; pictures and the clock hang")
	_check_finishes(file)
	await _check_hand()
	d.selected = screen
	d._sync(false)
	print("ROOM DESIGNER TEST: %s" % ("PASS" if _failed == 0 else "%d FAILED" % _failed))
	DirAccess.remove_absolute(d.settings.store_path)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shot="):
			return
	get_tree().quit(1 if _failed > 0 else 0)


## A wallpaper is looked at, chosen, kept by name and undone; a room of an older file opens in
## what it had, its furniture as far from the back wall as it was.
func _check_finishes(file: Dictionary) -> void:
	var d := _designer
	_check(not file.has("paper") and not file.has("ground"), "a room nobody papered says nothing of it")
	var paper := d._finishes.papers[1]
	d._on_swatch_pointed(paper, true)
	_check(d.design.paper == &"", "a wallpaper under the hand is only shown")
	d._on_swatch_chosen(paper, true)
	d._on_swatch_chosen(d._finishes.floors[1], false)
	var kept := DesignStore.new(d.settings).design_of(d.kind)
	_check(kept.paper == paper.id and kept.ground == d._finishes.floors[1].id, "one clicked is kept with the room")
	d._undo_last()
	d._undo_last()
	_check(d.design.paper == &"" and d.design.ground == &"", "and undone")
	_check(d._finishes.paper(&"no_such_paper") == d._finishes.papers[0], "an unknown wallpaper is the first one")
	var deep := file.duplicate(true)
	deep["depth"] = d.settings.depth + 1.5
	var was := RoomDesign.from_dict(file, d.settings).items[0]
	var now := RoomDesign.from_dict(deep, d.settings).items[0]
	_check(is_equal_approx(now.z, was.z + 0.75), "a room that was deeper keeps its distance to the back wall")


## With the mouse: a piece from the drawer goes on the floor and leaves the hand, is dragged
## to other squares but not onto others, and undone; the room turns, and fits its place from
## every side.
func _check_hand() -> void:
	var d := _designer
	d._choose_kind(_index_of(&"small_apartment"))
	d._clear()
	await get_tree().process_frame
	var view := d._preview
	d._arm(&"fridge")
	_mouse(_on_floor(1.0, 0.0), true)
	_mouse(_on_floor(1.0, 0.0), false)
	_check(d.design.items.size() == 1 and d.armed == &"" and d.selected == d.design.items[0],
			"a click on the floor puts the piece there and it leaves the hand")
	var fridge := d.selected
	var tag := d._tag.paper()
	_check(d._tag.visible and not tag.intersects(view.marked()), "its tag hangs clear of it")
	d._arm(&"bed_metal")
	_mouse(_on_floor(6.0, 0.0), true)
	_mouse(_on_floor(6.0, 0.0), false)
	var from := fridge.x
	_mouse(_on_floor(fridge.x, fridge.z), true)
	_glide(_on_floor(fridge.x + 1.0, fridge.z))
	_check(fridge.x > from and not view._refused.has_area(), "it is dragged across the floor")
	_glide(_on_floor(6.0, 0.0))
	_check(view._refused.has_area() and fridge.x < 5.0, "but not onto a bed, which is said in red")
	_mouse(_on_floor(6.0, 0.0), false)
	_check(not view._refused.has_area() and d._tag.visible, "let go, it stays where it could stand")
	var out := 0
	for yaw: float in [-1.0, -0.3, 0.0, 0.3, 1.2]:
		view._camera.yaw = yaw
		view._look()
		for corner in view._camera.corners:
			out += 0 if view.place.grow(1.0).has_point(view._seen(corner)) else 1
	_check(out == 0, "the whole room is in its place from every side")
	view._camera.yaw = d.settings.view_yaw
	view._look()
	for layout: DesignerLayout in [d.settings.on_phone_lying, d.settings.on_phone_standing, d.settings.on_desk]:
		d._layout = layout
		d._page.build(layout)
		d._lay_out()
		_check(view.place.has_area() and not view.place.intersects(d._page.get_rect()),
				"the drawer is beside the room on a screen of %s" % layout.screen)


## The screen point over the room's ground floor at `x` metres from its left, `z` deep.
func _on_floor(x: float, z: float) -> Vector2:
	var view := _designer._preview
	return view._seen(Vector3(x - view._width() / 2.0, 0.0, z))


func _mouse(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	event.position = at
	_designer._preview._gui_input(event)


func _glide(to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	_designer._preview._gui_input(event)


## A file from when rooms had levels still opens, as the one room there is now.
func _check_old_file(file: Dictionary) -> void:
	var low := file.duplicate(true)
	low["level"] = 2
	var high := file.duplicate(true)
	high["level"] = 3
	high["items"] = []
	_designer.store._take(JSON.stringify({"rooms": [high, low]}))
	_check(_designer.design.items.size() == 3 and _designer.design.key() == RoomDesign.key_of(_designer.kind.id),
			"a file with old levels opens with its lowest")


func _index_of(id: StringName) -> int:
	for i in _designer.kinds.size():
		if _designer.kinds[i].id == id:
			return i
	return 0


func _put(model: StringName, col: int, row: int, x: float) -> RoomDesign.Item:
	var d := _designer
	d._snapshot()
	var o := d.catalog.new_item(model, row, col * d.settings.bay_width + x, 0.0, d.design.items)
	if FurnitureSpots.type_of(o, d.catalog) == FurnitureCatalog.Place.Type.FLOOR:
		FurnitureSpots.settle(o, d.catalog, d.kind, d.design.items)
	d.design.items.append(o)
	d._on_edited()
	return o


## Floor pieces take whole squares and never overlap; pictures stay on the wall; a
## sidecar file wins over the lists.
func _check_placement() -> void:
	var d := _designer
	var step := d.settings.grid_step
	d._choose_kind(_index_of(&"family"))
	d._clear()
	var bed := _put(&"bedDouble", 0, 0, 1.13)
	var r := FurnitureSpots.area(bed, d.catalog)
	var on_grid := func(v: float) -> bool: return is_equal_approx(fposmod(v, step), 0.0) \
			or is_equal_approx(fposmod(v, step), step)
	_check(bed.y == 0.0 and on_grid.call(r.position.x) and on_grid.call(r.position.y + d.settings.depth / 2.0) \
			and on_grid.call(r.end.x), "a bed takes whole %.1f m squares (%s)" % [step, FurnitureSpots.squares(bed, d.catalog)])
	var side := _put(&"bedDouble", 0, 0, 1.13)
	_check(not FurnitureSpots.area(side, d.catalog).grow(-0.01).intersects(r), "a second bed put on it moves to free squares")
	_check(not FurnitureSpots.move_to(side, bed.x, bed.z, d.catalog, d.kind, d.design.items),
			"and cannot be dragged onto the first")
	var full := 0
	for i in 60:
		var o := d.catalog.new_item(&"bedDouble", 0, 2.0, 0.0, d.design.items)
		if not FurnitureSpots.settle(o, d.catalog, d.kind, d.design.items):
			break
		d.design.items.append(o)
		full += 1
	var overlaps := 0
	for a in d.design.items:
		for b in d.design.items:
			if a != b and a.row == b.row and FurnitureSpots.area(a, d.catalog).grow(-0.01).intersects(FurnitureSpots.area(b, d.catalog)):
				overlaps += 1
	_check(full < 60 and overlaps == 0, "a full floor takes no more beds (%d more fit), none overlap" % full)
	d._clear()
	var chair := _put(&"chair", 0, 0, 1.0)
	var seen := func(x: float) -> Vector2: return d._preview._seen(Vector3(x - d._preview._width() / 2.0, 0.0, 0.3))
	d._preview.picked.emit(chair)
	d._preview._press(seen.call(chair.x + 2.0))
	d._preview._release()
	_check(chair.x > 1.5 and d.selected == chair, "a click on the floor sends the picked piece there (%.1f)" % chair.x)
	d._clear()
	var pic := d.catalog.new_item(&"picture_landscape", 0, 2.0, 0.0, d.design.items)
	FurnitureSpots.hang(pic, 1.9, d.catalog, d.kind)
	var z := pic.z
	FurnitureSpots.hang(pic, 300.0, d.catalog, d.kind)
	_check(pic.z == z and z < 0.0 and pic.x < d._preview._width(), "a picture slides along the back wall only")
	var model := &"bedDouble"
	var path := d.catalog._folder_of(model) + String(model) + ".place.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_check(true, "(sidecar check skipped: the model folder is read-only)")
		return
	file.store_string(JSON.stringify({"type": "wall", "scale": 1.5, "footprint": [1.0, 0.5]}))
	file.close()
	var fresh := FurnitureCatalog.new(d.settings)
	var place := fresh.place_of(model)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(place.type == FurnitureCatalog.Place.Type.WALL and is_equal_approx(place.scale, 1.5) \
			and place.footprint == Vector2(1.0, 0.5) and place.wall_height == d.settings.default_wall_height,
			"a model's .place.json wins over the lists")


func _check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failed += 1
