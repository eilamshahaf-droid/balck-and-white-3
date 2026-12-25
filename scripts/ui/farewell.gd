class_name Farewell
extends CanvasLayer
## The end of the district. Six blocks are won, and the last office gives up by itself: the
## desk is cleared but for the row of blocks, the lights go out from the top floor down, the
## clerk comes out, drops his keys, and the sign in the window is turned over. Then City Hall's
## certificate, the Secretary's word on it, and Next district, Keep playing or New game. A click skips to the
## certificate. The city is never stopped. It waits until the player is back in the city and has no paper open
## (somebody knocks meanwhile, and after a while comes in), and
## a city filed before the certificate was read shows it when it opens again.

const F: FarewellSettings = preload("res://data/farewell.tres")
const S: UiSettings = preload("res://data/ui.tres")
const THEME: Theme = preload("res://data/ui_theme.tres")
const Sfx := preload("res://scripts/sfx.gd")
const DOOR_NEAR := 1.5     # metres from the front that a door of it can stand
const DOOR_MIDDLE := 0.7   # from a door's hinge to its middle
const GAME := "res://scenes/main.tscn"

enum Part { NONE, WAITS, SHOW, CERTIFICATE }

@export var districts: Districts
@export var economy: Economy
@export var rig: GodCamera
@export var city: City
@export var party: BlockParty
@export var pull: Pull
@export var boards: KeyMarkers
@export var marks: BlockMarks
@export var desk: CanvasLayer
@export var saving: Saving
@export var screens: StageScreens
@export var stamps: Stamps
@export var seals: Seals
@export var appeals: Appeals
@export var editor: RoomEditor
@export var frame: DeskFrame
@export var hand: GodHand
@export var rooms: Rooms
@export var favour: Favour
@export var life: StreetLife
@export var decrees_show: EdictShow

var _part := Part.NONE
var _read := false        # the certificate was on the desk, and put away
var _wait := 0.0
var _knocks := 0.0        # seconds he has been at the door
var _clock := 0.0         # seconds since the last block's tune
var _show: Tween
var _root := Control.new()
var _strip := PanelContainer.new()
var _key: UiIcon
var _sign: OfficeSign
var _keys: TextureRect    # his keys, on the street and in the air
var _papers: Control      # the certificate and what goes with it
var _dark: MeshInstance3D
var _door: MeshInstance3D
var _clerk: Clerk
var _last: LastSeal       # the end of a district full of seals
var _along: Carried       # what goes to the next district
var _before := Vector3.INF   # where the player looked before: how it was turned, and how far away
var _before_at := Vector3.ZERO   # and at what


func _ready() -> void:
	_root.theme = THEME
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.draw.connect(_draw_strings)
	add_child(_root)
	districts.block_changed.connect(_on_block_changed)
	pull.last_waits.connect(func() -> void: Voice.say_as(self, &"secretary", F.knock_words))
	set_process(false)


func is_on() -> bool:
	return _part == Part.SHOW or _part == Part.CERTIFICATE


func _on_block_changed(_block: int, state: Districts.State) -> void:
	if state != Districts.State.LEFT:
		return
	if FloatingNote.quiet:   # a city filed after that
		_darken(1.0)
	elif DisplayServer.get_name() == "headless":   # the checks begin it themselves
		seals.let_fall(seals.S.falls_after)
	else:
		_part = Part.WAITS
		_wait = F.starts_after
		set_process(true)


func _process(delta: float) -> void:
	_clock += delta
	match _part:
		Part.WAITS:
			_wait_for_player(delta)
		Part.SHOW:
			_place_sign()
		_:
			set_process(false)


## Whoever is in a house or reads something should see the end: City Hall knocks, and comes in after a while.
func _wait_for_player(delta: float) -> void:
	if screens.is_open() or appeals.parting:
		return
	var is_busy := not economy.in_city or frame.is_taken()
	if is_busy:
		if _knocks == 0.0:
			Voice.say_as(self, &"secretary", F.knock_words)
		_knocks += delta
		if _knocks < F.knocks_for:
			return
		editor.close()
		_wait = 0.0
	_wait -= delta
	if _wait <= 0.0:
		begin()


## A press is no press on the city while the office gives up: it goes on to the certificate.
func _input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if _part == Part.SHOW and _last and button and button.button_index == MOUSE_BUTTON_LEFT:
		if not button.pressed:
			_last.release(button.position)
			return
		if _last.press(button.position):
			if not _last.is_held():   # else the glove closes on it, too
				get_viewport().set_input_as_handled()
			return
	if _part != Part.SHOW or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton or event is InputEventKey:
		get_viewport().set_input_as_handled()
		if event is InputEventKey or (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			skip()


# --- The last office gives up ---

func begin() -> void:
	_part = Part.SHOW
	_clock = 0.0
	desk.visible = false
	_root.visible = true
	_lay_strip()
	get_tree().create_timer(BackgroundSound.until_beat(), false).timeout.connect(
			Sfx.ui.bind(get_tree(), &"last_block"))
	party.clear()
	var office := districts.buildings[districts.left_office()]
	_before = Vector3(rig.target_yaw, rig.target_pitch, rig.target_distance)
	_before_at = rig.target_pivot
	_fly_before(office)
	_clear_view(office)
	_show = create_tween()
	_show.tween_interval(F.lights_at)
	if StageProfile.now().sealed:
		_last = LastSeal.new(seals, rig, city, hand, office)
		_last.over.connect(show_certificate)
		_root.add_child(_last)
	else:
		_show.tween_callback(_hang_sign)
	var floors := city.plan.buildings[districts.left_office()].stairs.size()
	for k in floors:
		_show.tween_callback(_darken.bind((k + 1.0) / floors))
		_show.tween_interval(F.lights_take / floors)
	set_process(true)
	if _last:
		_show.tween_callback(_last.go_near.bind(_door_of(office)))
		_show.tween_interval(F.near_takes)
		_show.tween_callback(_last.begin)
		return
	_show.tween_interval(F.clerk_at - F.lights_at - F.lights_take)
	_show.tween_callback(_let_clerk_out.bind(office))
	_show.tween_interval(F.keys_at - F.clerk_at)
	_show.tween_callback(_drop_keys)
	_show.tween_interval(F.turns_at - F.keys_at)
	_show.tween_callback(func() -> void: _sign.turn_over())
	_show.tween_interval(F.keys_fly_at - F.turns_at)
	_show.tween_callback(_send_keys)
	_show.tween_interval(F.ends_at - F.keys_fly_at)
	_show.tween_callback(show_certificate)


## To where the front of `office` can be seen whole.
func _fly_before(office: Node3D) -> void:
	var size := BuildingBox.size_of(office)
	rig.face(office, maxf(maxf(size.x, size.y) * F.distance_share, F.least_distance), F.asides, F.pitches)


## Nothing stands before `office`; null: the city is whole again.
func _clear_view(office: Node3D) -> void:
	rig.glass.look_through_to(office)
	boards.show_alone(office)
	marks.visible = office == null


## Straight on to the certificate.
func skip() -> void:
	if _part == Part.SHOW:
		_show.kill()
		show_certificate()


## All that is left of the desk: the row of blocks, and a place for the keys at its end.
func _lay_strip() -> void:
	_strip.theme_type_variation = &"TapeStrip"
	_strip.position = F.strip_at
	_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 14)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strip.add_child(line)
	var row := BlockRow.new(F.row_tall)
	row.show_blocks(districts.freed_count(), districts.settled_count() - districts.freed_count())
	line.add_child(row)
	_key = UiIcon.new(UiIcon.Kind.KEY)
	_key.custom_minimum_size = F.key_size
	_key.modulate.a = 0.0
	line.add_child(_key)
	_root.add_child(_strip)


func _hang_sign() -> void:
	_sign = OfficeSign.new()
	_root.add_child(_sign)
	_place_sign()
	_sign.modulate.a = 0.0
	create_tween().tween_property(_sign, ^"modulate:a", 1.0, F.steps)


## Two corners of the roof's front edge, on the screen.
func _roof_edge() -> PackedVector2Array:
	var office := districts.buildings[districts.left_office()]
	var half := BuildingBox.size_of(office) / 2.0
	var out := PackedVector2Array()
	for side: float in [1.0, -1.0]:   # its front looks along -z, so its right is our left
		out.append(rig.camera.unproject_position(office.to_global(Vector3(half.x * 0.7 * side, half.y, -half.z))))
	return out


func _place_sign() -> void:
	if _sign == null:
		return
	var edge := _roof_edge()
	_sign.position = (edge[0] + edge[1]) / 2.0 + Vector2(-_sign.size.x / 2.0, F.sign_string)
	_root.queue_redraw()


func _draw_strings() -> void:
	if _sign == null or _part != Part.SHOW:
		return
	var edge := _roof_edge()
	var width := absf(_sign.scale.x)
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		_root.draw_line(edge[side], _sign.corner(way * width), Color(S.twine, _sign.modulate.a), 3.0, true)


## The lights are out in the top `share` of the office's floors.
func _darken(share: float) -> void:
	var office := districts.buildings[districts.left_office()]
	var size := BuildingBox.size_of(office)
	if _dark == null:
		_dark = _add_glow(office, SharedMeshes.box(Vector3.ONE), F.dark)
	_dark.scale = Vector3(size.x + F.dark_clear * 2.0, size.y * share, size.z + F.dark_clear * 2.0)
	_dark.position.y = size.y * (1.0 - share) / 2.0


## A shape on the office in one flat colour, whatever the light.
func _add_glow(office: Node3D, mesh: Mesh, color: Color) -> MeshInstance3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var out := MeshInstance3D.new()
	out.add_to_group(&"no_toon")
	out.mesh = mesh
	out.material_override = paint
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	office.add_child(out)
	return out


## The foot of the office's street door, in its own space.
func _door_of(office: Node3D) -> Vector3:
	var half := BuildingBox.size_of(office) / 2.0
	var foot := Vector3(0.0, -half.y, -half.z)
	for door: Node3D in get_tree().get_nodes_in_group("doors"):
		var at := office.to_local(door.global_position)
		if absf(at.x) < half.x and absf(at.z + half.z) < DOOR_NEAR:
			foot.x = at.x + DOOR_MIDDLE * signf(door.global_basis.x.dot(office.global_basis.x))
	return foot


func _let_clerk_out(office: Node3D) -> void:
	var foot := _door_of(office)
	_door = _add_glow(office, SharedMeshes.box(Vector3.ONE), F.door_color)
	_door.scale = Vector3(F.door.x, F.door.y, 0.1)
	_door.position = foot + Vector3(0.0, F.door.y / 2.0, -F.dark_clear - 0.1)
	_clerk = Clerk.dressed()
	_clerk.remove_from_group(&"god_grabbable")
	city.add_child(_clerk)
	_clerk.scale_by(F.clerk_scale)
	var step := office.to_global(foot + Vector3.FORWARD)
	_clerk.global_position = Vector3(step.x, 0.0, step.z)
	_clerk.go_home(city, city.node_position(city.farthest_node(step)), 0.0)


func _drop_keys() -> void:
	_keys = TextureRect.new()
	_keys.texture = S.icon(UiIcon.Kind.KEY)
	_keys.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_keys.size = F.keys_size
	_keys.pivot_offset = F.keys_size / 2.0
	_root.add_child(_keys)
	var office := districts.buildings[districts.left_office()]
	var ground := office.to_global(_door_of(office) + Vector3.FORWARD * 2.5)
	var at := rig.camera.unproject_position(ground) - F.keys_size / 2.0
	_keys.position = at - Vector2(0.0, F.keys_drop)
	_keys.rotation_degrees = -60.0
	var fall := create_tween()
	fall.tween_property(_keys, ^"position", at, F.steps * 1.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	fall.parallel().tween_property(_keys, ^"rotation_degrees", 16.0, F.steps)


## Into their place at the end of the row.
func _send_keys() -> void:
	var to := _key.get_global_rect()
	var fly := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	fly.tween_property(_keys, ^"position", to.get_center() - F.keys_size / 2.0, F.keys_fly)
	fly.parallel().tween_property(_keys, ^"rotation_degrees", 0.0, F.keys_fly)
	fly.parallel().tween_property(_keys, ^"scale", Vector2.ONE * to.size.y / F.keys_size.y, F.keys_fly)
	fly.tween_callback(func() -> void:
		_keys.visible = false
		_key.modulate.a = 1.0)


# --- The certificate ---

func show_certificate() -> void:
	if _part == Part.CERTIFICATE:
		return
	_part = Part.CERTIFICATE
	desk.visible = false
	_root.visible = true
	for thing: Control in [_strip, _sign, _keys]:
		if thing:
			thing.visible = false
	_root.queue_redraw()
	if _last:
		_last.put_away()
	_clear_view(null)
	_darken(1.0)
	_papers = Control.new()
	_papers.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_papers)
	var dim := ColorRect.new()
	dim.color = F.dim
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_papers.add_child(dim)
	var free := districts.freed_count()
	var sheet := Certificate.new(city.plan.districts[city.plan.start_district].name, free,
			districts.settled_count() - free, F.played_line(stamps.housed(), stamps.thrown, floori(stamps.won_at / 60.0)),
			stamps.before, stamps.fresh)
	_papers.add_child(sheet)
	var photo := StreetPhoto.new(life.sights() + decrees_show.sights())
	_papers.add_child(photo)
	_follow(photo, 1)
	_add_card(F.line_for(free))
	_add_buttons()
	sheet.play()
	party.throw_confetti(F.confetti, sheet.is_freedom())
	Pointer.ask(self, true)
	BackgroundSound.make_room()
	get_tree().create_timer(maxf(F.lands, F.tune_after - _clock)).timeout.connect(func() -> void:
		Sfx.ui(get_tree(), &"district_free" if sheet.is_freedom() else &"district_control"))


## The Secretary has the last word, on an index card held by a peg.
func _add_card(words: String) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Slip"
	card.position = F.card.position
	card.custom_minimum_size = F.card.size
	card.rotation_degrees = F.card_tilt
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	card.add_child(box)
	var header := Label.new()
	header.text = F.card_header
	header.theme_type_variation = &"FormHeader"
	box.add_child(header)
	var line := Label.new()
	line.text = words
	line.theme_type_variation = &"CardLine"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(line)
	card.draw.connect(func() -> void:
		card.draw_texture_rect(S.peg_texture,
				Rect2(Vector2(card.size.x * 0.66, -S.peg_size.y * 0.55), S.peg_size), false))
	_papers.add_child(card)
	_follow(card, 1)


func _add_buttons() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 30)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.position = Vector2(F.sheet.position.x, F.buttons_top)
	row.custom_minimum_size.x = F.sheet.size.x
	_papers.add_child(row)
	var has_next := StageProfile.exists(StageProfile.now().next)
	if has_next:
		var on := Button.new()
		on.text = F.next_district
		on.theme_type_variation = &"TapeButtonBig"
		on.pressed.connect(_go_on)
		row.add_child(on)
	var keep := Button.new()
	keep.text = F.keep_playing
	keep.theme_type_variation = &"TapeButton" if has_next else &"TapeButtonBig"
	if has_next:
		keep.add_theme_font_size_override(&"font_size", 28)
	keep.pressed.connect(keep_playing)
	row.add_child(keep)
	var fresh := Button.new()
	fresh.text = F.new_game
	fresh.theme_type_variation = &"TapeButton"
	fresh.add_theme_font_size_override(&"font_size", 28)
	row.add_child(fresh)
	var left := Label.new()   # after the words, on the same tape
	left.text = Stamps.to_go()
	left.theme_type_variation = &"FormHint"
	left.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fresh.add_child(left)
	if left.text != "":
		fresh.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var words := fresh.get_minimum_size()
		fresh.custom_minimum_size.x = words.x + left.get_minimum_size().x + F.stamps_to_go_gap
		left.position.x = words.x - fresh.get_theme_stylebox(&"normal").content_margin_right + F.stamps_to_go_gap
		left.size.y = words.y
	fresh.pressed.connect(func() -> void:
		if fresh.text == F.new_game:   # the won city is thrown away: not by one click
			fresh.text = F.new_game_sure
			fresh.alignment = HORIZONTAL_ALIGNMENT_CENTER
			left.visible = false
		else:
			_leave_for(StageProfile.FIRST))
	_follow(row, 2)


## Comes `turn` steps after the certificate has landed.
func _follow(paper: Control, turn: int) -> void:
	paper.modulate.a = 0.0
	create_tween().tween_property(paper, ^"modulate:a", 1.0, F.steps).set_delay(F.lands + F.steps * turn)


## The city goes on, with nobody left in it to stamp anything.
func keep_playing() -> void:
	_read = true
	_part = Part.NONE
	_root.visible = false
	_papers.queue_free()
	desk.visible = true
	Pointer.ask(self, false)
	if _before.is_finite():   # not down in the street, before the office's door
		rig.target_yaw = _before.x
		rig.target_pitch = _before.y
		rig.fly_to(_before_at, false, _before.z)
	saving.save()


## To the next district: the papers slide off, and one house is chosen to come along.
func _go_on() -> void:
	saving.write(Saving.kept(StageProfile.now().id))   # as it stands now, for a later day
	create_tween().tween_property(_papers, ^"position:x", -_root.size.x, F.slide_seconds)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	Pointer.ask(self, false)
	var choice := HouseChoice.new(districts, rooms, economy, rig, hand, editor.photographer())
	choice.how = Packing.how_it_ended(districts)
	choice.chosen.connect(_take_along)
	choice.gone.connect(func() -> void: _leave_for(StageProfile.now().next, F.slide_seconds))
	_root.add_child(choice)


## House `index` comes along; -1: none.
func _take_along(index: int) -> void:
	_along = Packing.carry(index, districts, rooms, favour.had_fixer())


## A new city, in that district, with what comes along; its card takes `slide` seconds to come in from the right.
func _leave_for(stage: StringName, slide := 0.0) -> void:
	saving.close()
	Saving.set_aside()
	Carried.choose(_along)
	StageProfile.choose(stage)
	Pointer.ask(self, false)
	LoadingScreen.go(get_tree(), GAME, slide, RoadCard.new(_along, StageProfile.now()) if _along else null)


# --- Saving ---

func to_save() -> bool:
	return _read


func from_save(read: bool) -> void:
	_read = read
	if districts.is_won() and not read:
		show_certificate.call_deferred()
