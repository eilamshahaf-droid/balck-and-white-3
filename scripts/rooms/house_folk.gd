class_name HouseFolk
extends RefCounted
## Who is at home in the dollhouse: the people of its rooms and of its bare places as clothes pegs, how the
## tenants greet the player, and the card on the door of a shop that has no licence.

var settings: DollhouseSettings
var shape: HouseShape
var rooms: Rooms
var economy: Economy
var pictures: RoomPictures
var house: HousePainter
var names: PeopleNames
var notes: HouseNotes
var drafts: DraftPainter
## Whose words stand over their room, or null.
var speaker: BuildingLayout.Piece

var _on: DollhouseView
var _tenants := PegPeople.Manner.new()   # what they are doing
var _doing: Tween


func _init(on: DollhouseView) -> void:
	_on = on


## The tenants who stay wave.
func wave() -> void:
	_stand_still()
	_doing = _on.create_tween()
	_add_wave()


func _add_wave() -> void:
	_doing.tween_method(func(far: float) -> void:
		_tenants.wave = far
		_on.queue_redraw(), 0.0, 1.0, settings.wave_seconds)


func _stand_still() -> void:
	if _doing:
		_doing.kill()
	speaker = null
	_tenants.wave = 0.0
	_tenants.away = 0.0
	_tenants.one = false


## The first time in a house that asked you in: its people turn round, one of them waves, and
## what they have to say stands over them a while.
func _meet(host: BuildingLayout.Piece) -> void:
	host.greeted = true
	_stand_still()
	_tenants.away = 1.0
	_tenants.one = true
	_doing = _on.create_tween()
	_doing.tween_interval(settings.back_seconds)
	_doing.tween_method(func(left: float) -> void:
		_tenants.away = left
		_on.queue_redraw(), 1.0, 0.0, settings.turn_seconds)
	_doing.tween_callback(func() -> void: speaker = host)
	_add_wave()
	_doing.tween_interval(settings.greet_seconds - settings.wave_seconds)
	_doing.tween_callback(func() -> void:
		speaker = null
		_on.queue_redraw())


## The planner was opened on this house: what waves waves, what swings swings.
func greet() -> void:
	var hosts := rooms.layout_of(_on.index).pieces.filter(func(p: BuildingLayout.Piece) -> bool:
		return p.tenant and not p.greeted and rooms.tenant_of(_on.index).has_sign())
	if hosts.is_empty():
		wave()
	else:
		_meet(hosts[0])


## Who lives in the homes and works in the rest, as clothes pegs, and dashed whoever is
## still missing.
func draw(layout: BuildingLayout) -> void:
	names.begin(_on.index)
	for piece in layout.pieces:
		if not _on.away.has(piece) and not drafts.is_rising(piece) and piece.taped <= 0.0:
			var feet := PegPeople.draw_room(_on, piece, shape.place_of_people, settings, pictures.people_of(piece.kind), _tenants)
			names.stand(piece, feet, PegPeople.seats_of(piece), settings.peg_width)
	_draw_first_people(layout)


## Who lives in the places with no room: on a crate, two in each.
func _draw_first_people(layout: BuildingLayout) -> void:
	var all := economy.sum_of(_on.index).plain
	var left := all
	for y in layout.rows:
		for x in layout.columns:
			var cell := Vector2i(x, y)
			if left <= 0 or not layout.is_free(cell) or layout.remembered_at(cell):   # they would look like its workmen
				continue
			var here := mini(left, Economy.S.plain_per_place)
			var seats: Array[Vector2i] = []
			for k in here:
				seats.append(Vector2i(1, 1))
			var pale := Color.TRANSPARENT if house.is_lit(cell) else settings.first_people_pale
			names.sit(PegPeople.draw(_on, shape.rect(cell), seats, hash(cell), settings, pale), all - left, settings.peg_width)
			left -= here
			var r := shape.rect(cell)
			var crate := r.size * settings.crate
			var box := Rect2(Vector2(r.get_center().x - crate.x / 2.0, r.end.y - settings.slab_width - crate.y), crate)
			var edge := PegPeople.toward(settings.crate_edge, pale)
			_on.draw_rect(box, PegPeople.toward(settings.crate_wood, pale))
			_on.draw_line(box.position + Vector2(0.0, crate.y / 2.0), Vector2(box.end.x, box.get_center().y), edge, 1.5)
			_on.draw_rect(box, edge, false, 1.5)


## The card on the door of every shop that waits for its licence: until when.
func draw_shut(layout: BuildingLayout) -> void:
	if not rooms.districts.is_unlicensed(_on.index):
		return
	for piece in layout.pieces:
		var row := FloorStrips.name_row(piece.kind)
		if piece.kind.seats() > 0 and not _on.away.has(piece):
			var from := piece.origin + Vector2i(row.x, row.y)
			notes.hang_shut(shape.rect(from).merge(shape.rect(from + Vector2i(row.z - 1, 0))))
