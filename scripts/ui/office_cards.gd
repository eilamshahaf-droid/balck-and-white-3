class_name OfficeCards
extends Control
## The loan and burying the file are commitments, so the Office's tags for them open a
## card first (LoanTicket, BuryFolder) and nothing is spent until it is agreed to. The
## game goes on behind it. "Not now", Esc or a click beside the card closes it. The
## numbers strip and the dial stay bright: they are what it will cost.

const Sfx := preload("res://scripts/sfx.gd")
const S: UiSettings = preload("res://data/ui.tres")
const F: FollowersSettings = preload("res://data/followers.tres")
const I: InspectorSettings = preload("res://data/inspectors.tres")

@export var menus: BuildingMenus
@export var districts: Districts
@export var treasury: Treasury
@export var faith: Faith
@export var inspectors: Inspectors
@export var dial: ExposureDial
## Out of sight while a card is up: they would lie over it.
@export var forms: AuditForms
@export var hud: Hud
@export var camera: Camera3D

var _card: OfficeCard
var _timer := 0.0
var _done := false   # agreed to: playing out


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	set_process(false)
	menus.card_requested.connect(open)


## Open the card for `id`: &"loan" or &"bury".
func open(id: StringName) -> void:
	_drop()
	if id == &"loan":
		var ticket := LoanTicket.new()
		ticket.stub_to = hud.counter_of(UiIcon.Kind.MONEY)
		_card = ticket
	else:
		_card = BuryFolder.new()
	add_child(_card)
	# On the side away from the Office, which it is about.
	var office := camera.unproject_position(districts.start_building().global_position)
	_card.position = Vector2(S.card_side if office.x > size.x / 2.0 else size.x - S.card_side - _card.size.x,
			(size.y - _card.size.y) / 2.0 - S.card_lift)
	_card.declined.connect(close)
	_card.agreed.connect(_agree)
	_card.finished.connect(close)
	_done = false
	_tell()
	forms.visible = false
	visible = true
	set_process(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # the glove is under the paper
	Sfx.ui(get_tree(), &"open")


func close() -> void:
	if not visible:
		return
	_drop()
	forms.visible = true
	visible = false
	set_process(false)
	dial.foresee(-1.0)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func _drop() -> void:
	if _card:
		_card.queue_free()
		_card = null


func _process(delta: float) -> void:
	_timer -= delta
	if _timer <= 0.0 and not _done:
		_timer = S.refresh
		_tell()


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		if not _done:
			close()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and not _done:
		close()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), S.card_dim)


## The card's numbers as they are now.
func _tell() -> void:
	if _card is LoanTicket:
		_card.tell(S.loan_words % [roundi(F.loan_owed), roundi(F.loan_repay_share * 100.0),
				roundi(F.loan_paperwork)], menus.why_not_loan())
		return
	var after := maxf(faith.exposure - I.bury_exposure, 0.0)
	_card.tell(S.bury_words % [roundi(faith.exposure * 100.0), roundi(after * 100.0),
			roundi(inspectors.bury_cost()), roundi(inspectors.bury_cost() * I.bury_growth)],
			inspectors.why_not_bury())
	dial.foresee(after)


func _agree() -> void:
	if _done:
		return
	_done = treasury.borrow() if _card is LoanTicket else inspectors.bury()
	if not _done:
		_tell()
		return
	Sfx.ui(get_tree(), &"choose")
	dial.foresee(-1.0)
	_card.play_out()
