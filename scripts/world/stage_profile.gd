class_name StageProfile
extends Resource
## What makes one district another one: its map, its prices, how strict City Hall is, which rooms
## there are and what the slip says. Everything that is the same in every district stays in the
## settings of its system. One file per district in data/stages/, load()ed: `tenants` holds a
## custom class. `now()` is the one being played; the title screen, Continue and "Next district"
## choose it before the city is made.

const FOLDER := "res://data/stages/%s.tres"
const FIRST := &"slums"

static var _now: StageProfile

@export var id := FIRST
@export var title := "The Slums"
## On the board at the end of the road to it (RoadCard).
@export var board := "CARBON COPY\nFLATS"
## The id of the district after it ("Next district" on the certificate); empty for none yet.
@export var next := &""
## Its map, written by tools/maplab/export_map.js.
@export_file("*.json") var map_path := "res://data/maps/trial/map.json"

@export_group("Its offices")
## The names on the offices of the closed blocks, in map order.
@export var key_names := PackedStringArray()
## What each of them holds until its block is won, in the same order: the id of a kind of room,
## the Fixer's envelope, or nothing. (The empty ones: the two big blocks' plots.)
@export var holds := PackedStringArray()

@export_group("Freeing a block")
## The first building of a block asks this many points, the second twice as many, and so
## on; every block freed before raises it by price_step.
@export var price := 40.0
@export var price_step := 15.0

@export_group("The Fixer")
## Share of an office's bar one action fills.
@export_range(0.0, 1.0) var quiet_fills := 0.25
@export_range(0.0, 1.0) var loud_fills := 0.45
@export_range(0.0, 1.0) var envelope_fills := 0.3

@export_group("City Hall")
## The first inspectors come so many seconds in, the next so many after the last: so many at once,
## and more with exposure (InspectorSettings.per_exposure). With one_to_office the first of
## them always goes to an office building.
@export var first_visit := 210.0
@export var next_visit := 120.0
@export var at_once := 1
@export var one_to_office := false
## Paperwork each takes at the door: this much, and so much more for every building you hold.
@export var demand := 45.0
@export var demand_per_building := 3.0

@export_group("Rooms")
## Kinds that are open from the start, whatever they wait for elsewhere (RoomKind.after_blocks and the like).
@export var open_rooms: Array[StringName] = []
## City Hall sealed one floor in every house before you came (Seals).
@export var sealed := false
## Can the pen be left in the petitions (Pen).
@export var pen := false
## So many blocks won, and things can be hung under the windows (Sills); 0 is never.
@export var sills_from := 0
## Kinds of room that stand in the headquarters when you come (EarlyRooms).
@export var early_rooms: Array[StringName] = []
## Who has a room in a building from the moment it signs over or asks you in, and stays: by the
## building's index in the map.
@export var tenants: Dictionary[int, HouseTenant] = {}
## So many blocks want something easy once `early_from` blocks are won (Wishes); the others wait for WishSettings.from_blocks.
@export var early_wishes := 0
@export var early_from := 1
## So many of those others want one house nobody has planned yet (WishKind.Rule).
@export var house_wishes := 0
## The house somebody leaves you once the first block is won (Shrine), or none.
@export var gift_house: GiftHouse

@export_group("The house that comes along")
## The free lot on your own block where the house from the district before is set down (Carried): its middle on the
## ground, where a house there looks (as in the map), and the most it can be along the street and back from it. No size: none comes.
@export var lot_middle := Vector2.ZERO
@export var lot_angle_degrees := 0.0
@export var lot_size := Vector2.ZERO
## No tree stands that near to it.
@export var lot_clear := 3.0
## The one that follows a player who starts in this district.
@export var stray: StrayHouse

@export_group("The end")
## Blocks that must be won before the last one gives up, and how many free or taken ones make
## the ending certain (Freedom or Control).
@export var blocks_to_win := 6
@export var free_to_win := 4
@export var taken_to_win := 3

@export_group("What is said about it")
## On the slip while blocks are being won, and by the Secretary after the first.
@export var goal := "Win six blocks"
@export var goal_news := "One. At six, City Hall gives up."
## What the Secretary says of what free blocks do to their street, and what is written under its photograph, in the
## order of StreetLife.Thing; empty: what StreetLifeSettings has.
@export var street_lines := PackedStringArray()
@export var street_captions := PackedStringArray()
## Their doors are striped, and this is the drawing of the god's glove on the sheet of chalk.
@export var striped_doors := false
@export var chalk_glove := 0
## What the Secretary's card beside the certificate says, by the number of free blocks: from this many on. Empty:
## what FarewellSettings has.
@export var card_lines: Dictionary[int, String] = {}


## The district being played. (For checks and pictures `-- --stage=<id>` says which.)
static func now() -> StageProfile:
	if _now == null:
		var asked := FIRST
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--stage="):
				asked = StringName(arg.trim_prefix("--stage="))
		choose(asked)
	return _now


## The next city opened is district `which`; the first one when there is none of that name.
static func choose(which: StringName) -> void:
	_now = of(which if exists(which) else FIRST)


static func of(which: StringName) -> StageProfile:
	return load(FOLDER % which)


static func exists(which: StringName) -> bool:
	return which != &"" and ResourceLoader.exists(FOLDER % which)


func key_name(k: int) -> String:
	return key_names[k % key_names.size()] if k >= 0 else ""


## The id of the kind of room office `k` holds; empty for none.
func held_by(k: int) -> StringName:
	return StringName(holds[k]) if k >= 0 and k < holds.size() else &""
