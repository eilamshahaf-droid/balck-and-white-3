class_name SoundCues
extends Node
## Listens to the game and plays what happened (Sfx events, files in data/sounds.tres):
## rooms fitted, money spent, paperwork taken, inspectors setting out and stamping,
## buildings taken, Reps trained. Also makes every button click. Sound only: nothing
## here changes the game.

const Sfx := preload("res://scripts/sfx.gd")
const JOIN_STEPS := 6   # joined_1 to joined_6

@export var districts: Districts
@export var rooms: Rooms
@export var treasury: Treasury
@export var faith: Faith
@export var campaigns: Campaigns
@export var inspectors: Inspectors
@export var population: Population
@export var breaches: Breaches
@export var economy: Economy
@export var appeals: Appeals
@export var flags: NeedFlags
@export var lawns: PlotLawns
@export var tapes: Tapes
@export var grants: Grants
@export var pencil: Pencil
@export var windows: SillView

var _money := 0.0
var _joined := 0   # the highest step of the tune that waits for the beat
var _need_wait := 0.0   # seconds until another building may call for something missing
var _clock := 0.0
var _room_at := -100.0    # when the last room stood,
var _room_frame := -1     # in which picture,
var _drawn_frame := -1    # and when that was a drawing that was paid for
var _quieter := 0.0       # dB: rooms one after another
var _bought_at := -100.0  # the coins were heard then

@onready var _s: SoundSettings = Sfx.settings()


func _ready() -> void:
	Sfx.watch_buttons(get_tree())
	_money = treasury.money
	rooms.placed.connect(func(i: int, _p: BuildingLayout.Piece) -> void: _on_room_placed(i))
	pencil.built.connect(func(_i: int, _p: BuildingLayout.Piece, _d: BuildingLayout.Piece) -> void:
		_drawn_frame = Engine.get_process_frames())
	rooms.room_closed.connect(func(i: int, _p: BuildingLayout.Piece, _l: StringName) -> void:
		_at(i, &"room_closed"))
	rooms.room_reopened.connect(func(i: int, _p: BuildingLayout.Piece) -> void:
		_at(i, &"room_reopened"))
	tapes.taped.connect(func(i: int, _p: BuildingLayout.Piece) -> void: _at(i, &"tape_on"))
	tapes.pulled.connect(func(i: int, _p: BuildingLayout.Piece) -> void:
		_at(i, &"tape_off")
		get_tree().create_timer(_s.rip_seconds, false).timeout.connect(_ui.bind(&"coins")))
	treasury.money_changed.connect(_on_money_changed)
	economy.pay_noticed.connect(func(_seconds: float) -> void:
		get_tree().create_timer(_s.notice_after, false).timeout.connect(func() -> void:
			if not districts.is_won():
				_on_beat(&"pay_notice")))
	economy.pay_ended.connect(func() -> void: _on_beat(&"pay_ended"))
	grants.applied.connect(_ui.bind(&"grant_sent"))
	grants.approved.connect(func(_count: int) -> void: _ui(&"grant_arrives"))
	flags.raised.connect(_on_sign_raised)
	faith.spent.connect(_on_paperwork_spent)
	campaigns.taken.connect(func(b: Node3D) -> void:
		if not districts.is_key(districts.index_of(b)):
			_ui(&"taken"))
	campaigns.mark_refused.connect(func(_b: Node3D, _why: String) -> void: _ui(&"error"))
	inspectors.sent.connect(func(_i: Inspector, from: Node3D) -> void: _near(from, &"inspector_out"))
	inspectors.look_started.connect(func(b: Node3D) -> void: _near(b, &"inspection_start"))
	inspectors.look_ended.connect(func(b: Node3D) -> void: _near(b, &"inspection_end"))
	inspectors.papers_shown.connect(func(b: Node3D, _c: float) -> void:
		get_tree().create_timer(_s.stamp_after, false).timeout.connect(_near.bind(b, &"stamp")))
	inspectors.short_taken.connect(func(b: Node3D, _t: float) -> void: _near(b, &"short"))
	inspectors.thrown.connect(_on_thrown)
	inspectors.landed.connect(_on_landed)
	inspectors.gave_up.connect(func(at: Vector3) -> void: Sfx.play(get_tree(), at, &"gave_up"))
	inspectors.fixer_caught.connect(func(b: Node3D) -> void: _near(b, &"caught"))
	appeals.started.connect(_on_appeal)
	appeals.knocked.connect(func(b: Node3D) -> void: _near(b, &"appeal_door"))
	appeals.thrown.connect(_on_thrown)
	appeals.landed.connect(_on_landed)
	appeals.answered.connect(func(b: Node3D, how: Appeals.How) -> void:
		if how == Appeals.How.HOMES:
			await get_tree().create_timer(Appeals.S.breath_seconds, false).timeout
		_near_on_beat(b, &"appeal_won" if how in [Appeals.How.PAID, Appeals.How.REP] else &"appeal_sent_home"))
	appeals.lost.connect(func(b: Node3D, office: bool) -> void:
		if office:
			_on_beat(&"appeal_office_lost")
		else:
			_near(b, &"appeal_building_lost"))
	population.rank_changed.connect(_on_rank_changed)
	population.canvasser_set_down.connect(func(_r: Resident, b: Node3D) -> void: _near(b, &"set_down"))
	population.fixer_set_down.connect(func(_r: Resident, b: Node3D) -> void: _near(b, &"set_down"))
	breaches.opened.connect(func(_b: Node3D) -> void: _ui(&"key_open"))
	lawns.plots.built.connect(func(k: int, _p: int) -> void: _near(lawns.lawns[k], &"room_placed"))
	lawns.plots.taken_out.connect(func(k: int, _p: int) -> void: _near(lawns.lawns[k], &"room_removed"))
	districts.building_joined.connect(_on_joined)
	districts.block_changed.connect(func(_b: int, state: Districts.State) -> void:
		if districts.settled_count() >= StageProfile.now().blocks_to_win:
			pass   # the last office gives up: Farewell has the tune for it
		elif state == Districts.State.TAKEN:
			_on_beat(&"block_taken")
		elif state == Districts.State.FREE:
			_later(_s.freed_after, &"block_freed"))


func _process(delta: float) -> void:
	_need_wait -= delta
	_clock += delta


func _ui(event: StringName) -> void:
	Sfx.ui(get_tree(), event)


func _later(seconds: float, event: StringName) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(_on_beat.bind(event))


## The tunes start with the song's next half beat, never more than half a second late.
func _on_beat(event: StringName) -> void:
	var wait := BackgroundSound.until_beat()
	if wait > 0.0:
		get_tree().create_timer(wait).timeout.connect(_ui.bind(event))
	else:
		_ui(event)


func _near_on_beat(node: Node3D, event: StringName) -> void:
	get_tree().create_timer(maxf(BackgroundSound.until_beat(), 0.01)).timeout.connect(_near.bind(node, event))


func _on_appeal(_clerk: Clerk, from: Node3D, _to: Node3D) -> void:
	if not Sfx.muted:
		get_tree().create_timer(_s.appeal_after, false).timeout.connect(_near_on_beat.bind(from, &"appeal_start"))


## The buildings of a block climb one tune: each starts where the last one stopped.
## Of several that join before the next half beat only the highest is heard, or they would add up.
func _on_joined(index: int) -> void:
	var is_first := _joined == 0
	_joined = maxi(_joined, clampi(districts.joined_in(districts.block_of(index)), 1, JOIN_STEPS))
	if is_first:
		get_tree().create_timer(maxf(BackgroundSound.until_beat(), 0.01)).timeout.connect(func() -> void:
			_ui(StringName("joined_%d" % _joined))
			_joined = 0)


## Something is missing: once a building, and not one after another. A room that closed has
## its own sound, and a building nobody has planned yet isn't in trouble.
func _on_sign_raised(building: Node3D, lack: Economy.Lack) -> void:
	if _need_wait <= 0.0 and lack in [Economy.Lack.NEEDS, Economy.Lack.WORKERS]:
		_need_wait = _s.need_every
		_call_for.call_deferred(building, lack)


## Not on top of the room just placed, and not at all when the thing is there by then.
func _call_for(building: Node3D, lack: Economy.Lack) -> void:
	var rest := _room_at + _s.need_after_room - _clock
	while rest > 0.0:   # another room may have come meanwhile
		await get_tree().create_timer(rest, false).timeout
		if economy.lacks.lack_of(districts.index_of(building)) != lack:
			return
		rest = _room_at + _s.need_after_room - _clock
	_near(building, &"need_unmet")


## One after another they get quieter, so that ten in a row aren't a machine gun.
func _on_room_placed(index: int) -> void:
	var since := _clock - _room_at
	if since >= _s.row_ends:
		_quieter = 0.0
	elif since < _s.row_gap:
		_quieter = minf(_quieter + _s.row_step, _s.row_most)
	_room_at = _clock
	_room_frame = Engine.get_process_frames()
	_near(districts.buildings[index], &"room_placed", db_to_linear(-_quieter))


## Only a swing swishes. Whoever is set down is heard when his feet touch the ground.
func _on_thrown(who: Inspector) -> void:
	if who.flung:
		_near(who, &"thrown")


func _on_landed(who: Inspector, speed: float) -> void:
	if who.flung:
		Sfx.play(get_tree(), who.global_position, &"soft", speed / _s.thud_speed)
	else:
		_near(who, &"set_down")


func _near(node: Node3D, event: StringName, loudness := 1.0) -> void:
	if is_instance_valid(node):
		Sfx.play(get_tree(), node.global_position, event, loudness)


func _at(index: int, event: StringName) -> void:
	if districts.buildings[index]:
		_near(districts.buildings[index], event)


func _on_money_changed(money: float) -> void:
	if absf(money - _money) >= _s.coins_min and not grants.is_paying() and not windows.is_sweeping():   # the envelope has coins of its own, a sweep clicks
		_clink.call_deferred()   # by then it is known whether a room was bought
	_money = money


## Coins; under a room they are only heard with the first of a row, and a drawing that is paid for says enough itself.
func _clink() -> void:
	var now := Engine.get_process_frames()
	if now == _drawn_frame:
		return
	if now != _room_frame:
		_ui(&"coins")
	elif _clock - _bought_at >= _s.row_ends:
		_bought_at = _clock
		get_tree().create_timer(_s.coins_after_room, false).timeout.connect(_ui.bind(&"purchase"))


## Paperwork handed over rustles.
func _on_paperwork_spent(amount: float, use: StringName) -> void:
	if amount >= 1.0 and not use in [&"appeal", &"grant"]:   # those have a sound of their own
		_rustle.call_deferred()


func _rustle() -> void:
	if Engine.get_process_frames() != _drawn_frame:
		_ui(&"pages")


func _on_rank_changed(_who: Resident, old: Resident.Rank, new: Resident.Rank) -> void:
	if new in [Resident.Rank.MISSIONARY, Resident.Rank.AGENT] and old < new:
		_ui(&"trained")
