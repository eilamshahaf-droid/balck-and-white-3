class_name RoomDesignerSettings
extends Resource
## Tunables for the room designer (scenes/room_designer.tscn): the size of a place, the
## furniture on offer and how it is sorted, the view and the screen.

@export_group("A place")
## Metres across one bay, up one floor, and from the back wall to the open front.
@export var bay_width := 4.0
## Scale D (Eilam, 2026-12-23): low and shallow, so that more goes in.
@export var floor_height := 3.2
@export var depth := 3.5
## How close to the back or front wall an item may stand.
@export var wall_margin := 0.25
## Past this far from the middle (metres) an item counts as at the back or at the front.
@export var depth_band := 0.8
## The Back, Mid and Front buttons put an item this deep.
@export var depth_presets: Array[float] = [-1.5, 0.0, 1.5]

@export_group("Furniture")
## The Kenney models are about half of true size (a desk 0.38 m high): every piece with no
## scale of its own in a sidecar is drawn this many times its model size, a little over true
## size, as the Artist's are. An item's own scale is on top of it, so files keep metres of
## the room.
@export var furniture_scale := 2.6
## Small things and wall pieces snap to this many metres.
@export var snap := 0.25
## Furniture on the floor takes whole squares of this many metres and no two pieces share
## one; a line is drawn every `grid_line` metres.
@export var grid_step := 0.25
@export var grid_line := 0.5
## A piece no bigger than this across (metres, as drawn) is a small thing: it stands on
## the floor or on a surface anywhere, taking no squares.
@export var small_max := 0.6
## Small things whatever their size: what goes on a table, chairs and stools (they tuck
## under desks and tables) and rugs (furniture stands on them).
@export var small := "^(chair|stool|rug|pillow|computer|laptop|radio|toaster|books|plantSmall" \
		+ "|television|kitchen(Microwave|CoffeeMachine|Blender)|lamp(Round|Square)Table" \
		+ "|desk_lamp|wastebin|cardboardBox)"
## How high a wall piece hangs when its sidecar says "wall" and gives no height.
@export var default_wall_height := 1.6
@export var grid_color := Color(0, 0, 0, 0.18)
@export var model_folder := "res://assets/models/kenney_furniture/"
@export var models: Array[StringName] = [
		&"bathroomCabinet", &"bathroomCabinetDrawer", &"bathroomMirror", &"bathroomSink",
		&"bathroomSinkSquare", &"bathtub", &"bear", &"bedBunk", &"bedDouble", &"bedSingle",
		&"bench", &"benchCushion", &"benchCushionLow", &"bookcaseClosed", &"bookcaseClosedDoors",
		&"bookcaseClosedWide", &"bookcaseOpen", &"bookcaseOpenLow", &"books", &"cabinetBed",
		&"cabinetBedDrawer", &"cabinetBedDrawerTable", &"cabinetTelevision",
		&"cabinetTelevisionDoors", &"cardboardBoxClosed", &"cardboardBoxOpen", &"ceilingFan",
		&"chair", &"chairCushion", &"chairDesk", &"chairModernCushion",
		&"chairModernFrameCushion", &"chairRounded", &"coatRack", &"coatRackStanding",
		&"computerKeyboard", &"computerMouse", &"computerScreen", &"desk", &"deskCorner",
		&"dryer", &"hoodLarge", &"hoodModern", &"kitchenBar", &"kitchenBarEnd",
		&"kitchenBlender", &"kitchenCabinet", &"kitchenCabinetCornerInner",
		&"kitchenCabinetCornerRound", &"kitchenCabinetDrawer", &"kitchenCabinetUpper",
		&"kitchenCabinetUpperCorner", &"kitchenCabinetUpperDouble", &"kitchenCabinetUpperLow",
		&"kitchenCoffeeMachine", &"kitchenFridge", &"kitchenFridgeBuiltIn",
		&"kitchenFridgeLarge", &"kitchenFridgeSmall", &"kitchenMicrowave", &"kitchenSink",
		&"kitchenStove", &"kitchenStoveElectric", &"lampRoundFloor", &"lampRoundTable",
		&"lampSquareCeiling", &"lampSquareFloor", &"lampSquareTable", &"lampWall", &"laptop",
		&"loungeChair", &"loungeChairRelax", &"loungeDesignChair", &"loungeDesignSofa",
		&"loungeDesignSofaCorner", &"loungeSofa", &"loungeSofaCorner", &"loungeSofaLong",
		&"loungeSofaOttoman", &"pillow", &"pillowBlue", &"pillowBlueLong", &"pillowLong",
		&"plantSmall1", &"plantSmall2", &"plantSmall3", &"pottedPlant", &"radio", &"rugDoormat",
		&"rugRectangle", &"rugRound", &"rugRounded", &"rugSquare", &"shower", &"showerRound",
		&"sideTable", &"sideTableDrawers", &"speaker", &"speakerSmall", &"stairs",
		&"stairsCorner", &"stairsOpen", &"stairsOpenSingle", &"stoolBar", &"stoolBarSquare",
		&"table", &"tableCloth", &"tableCoffee", &"tableCoffeeGlass", &"tableCoffeeGlassSquare",
		&"tableCoffeeSquare", &"tableCross", &"tableCrossCloth", &"tableGlass", &"tableRound",
		&"televisionAntenna", &"televisionModern", &"televisionVintage", &"toaster", &"toilet",
		&"toiletSquare", &"trashcan", &"washer", &"washerDryerStacked"
]
## The Artist's own pieces (made in Blender, same units and origin as Kenney's), offered
## beside them; their files and icons are in this folder.
@export var artist_folder := "res://assets/models/artist_furniture/"
@export var artist_models: Array[StringName] = [
		&"statue_stand", &"statue_hand_0", &"statue_hand_1", &"statue_hand_2", &"statue_hand_3",
		&"statue_bulbs", &"gods_tried", &"bench_gold", &"table_offerings", &"picture_plan",
		&"counter_straight", &"counter_end_l", &"counter_end_r", &"counter_corner",
		&"counter_register", &"display_case", &"safe", &"shelf_goods", &"file_cabinet",
		&"desk_lamp", &"wastebin", &"plant_fern", &"plant_ficus", &"plant_bigleaf",
		&"coffee_table_round", &"stool_round", &"floor_lamp",
		&"bookcase_tall", &"rug_round", &"picture_landscape", &"picture_portrait",
		&"picture_stripes", &"wall_clock",
		&"bed_boucle", &"bed_carved", &"sofa_mustard", &"sofa_navy", &"armchair_red",
		&"armchair_cream", &"chair_oak", &"table_marble", &"nightstand", &"dresser_carved",
		&"dresser_rustic", &"fridge", &"lamp_thimble", &"plant_monstera", &"plant_thimble",
		&"vase_blue",
		&"mail_cabinet", &"desk_oak", &"counter_shop", &"bed_metal",
		&"chair_barber", &"door_practice", &"board_secret", &"washer_front",
		&"shelf_goods_wood", &"shelf_files", &"rack_clothes", &"barrier_guard",
		&"desk_screens", &"parcel_pile", &"mirror_barber", &"typewriter",
		&"paper_stack", &"mannequin", &"board_lesson", &"shelf_paper",
		&"clothesline", &"can_giant", &"table_disguise", &"press_stamp", &"booth_guard",
		&"stove_iron", &"shelf_kitchen", &"clock_wall", &"tea_set", &"radio_old", &"suitcases",
		&"lamp_table", &"rug_rag", &"picture_oval", &"picture_landscape_gilt", &"rack_coats",
]
## The Artist's pieces not on offer: no longer, or only for the stairwell. A room that has one
## still shows it.
@export var retired_models: Array[StringName] = [&"armchair", &"sofa_two", &"chair_plain",
		&"stairs_flight", &"picture_portrait", &"picture_landscape"]
## What a piece is called on screen, where its file's name doesn't read well.
@export var shown_names := {
	&"counter_straight": "Counter", &"counter_end_l": "Counter, left end",
	&"counter_end_r": "Counter, right end", &"counter_corner": "Counter, corner",
	&"counter_register": "Counter with till", &"shelf_goods": "Shop shelf",
	&"bed_boucle": "Cream bed", &"bed_carved": "Carved bed",
	&"sofa_mustard": "Mustard sofa", &"sofa_navy": "Navy sofa",
	&"armchair_red": "Red armchair", &"armchair_cream": "Cream armchair",
	&"chair_oak": "Oak chair", &"table_marble": "Marble table",
	&"dresser_carved": "Carved dresser", &"dresser_rustic": "Rustic dresser",
	&"lamp_thimble": "Thimble lamp", &"plant_monstera": "Monstera",
	&"plant_thimble": "Thimble plant", &"plant_bigleaf": "Big-leaf plant",
	&"plant_fern": "Fern", &"plant_ficus": "Ficus", &"vase_blue": "Blue vase",
	&"bookcase_tall": "Tall bookcase", &"coffee_table_round": "Round coffee table",
	&"rug_round": "Round rug", &"stool_round": "Round stool",
	&"picture_landscape": "Picture, wide", &"picture_portrait": "Picture, tall",
	&"picture_stripes": "Picture, stripes",
	&"mail_cabinet": "Mail cabinet", &"desk_oak": "Oak desk",
	&"counter_shop": "Green counter", &"bed_metal": "Iron bed",
	&"chair_barber": "Barber's chair", &"door_practice": "Door to practise on",
	&"board_secret": "Board with red string", &"washer_front": "Washing machine",
	&"shelf_goods_wood": "Grocery shelf", &"shelf_files": "Shelf of files",
	&"rack_clothes": "Clothes rack", &"barrier_guard": "Barrier",
	&"desk_screens": "Desk of screens", &"parcel_pile": "Pile of parcels",
	&"mirror_barber": "Barber's mirror", &"paper_stack": "Stack of paper",
	&"board_lesson": "Blackboard", &"shelf_paper": "Stationery shelf",
	&"can_giant": "Giant can", &"stove_iron": "Iron stove", &"shelf_kitchen": "Kitchen shelf",
	&"clock_wall": "Old wall clock", &"tea_set": "Tea set", &"radio_old": "Old radio",
	&"lamp_table": "Table lamp", &"rug_rag": "Rag rug",
	&"picture_oval": "Portrait in a gold frame",
	&"picture_landscape_gilt": "Landscape in a gold frame", &"rack_coats": "Coats on hooks",
}
## The pieces made for this game, which come first in the drawer.
@export var handmade := "^(bed_|sofa_(mustard|navy)|armchair_(red|cream)|chair_oak|table_marble|nightstand|dresser_" \
		+ "|fridge$|lamp_thimble|plant_(monstera|thimble)|vase_|mail_cabinet|desk_oak|counter_shop" \
		+ "|chair_barber|door_practice|board_secret|washer_front|shelf_goods_wood|shelf_files|rack_clothes|barrier_guard" \
		+ "|desk_screens|parcel_pile|mirror_barber|typewriter|paper_stack|mannequin" \
		+ "|board_lesson|shelf_paper|clothesline|can_giant|table_disguise|press_stamp|booth_guard" \
		+ "|stove_iron|shelf_kitchen|clock_wall|tea_set|radio_old|suitcases|lamp_table|rug_rag" \
		+ "|picture_(oval|landscape_gilt)|rack_coats)"
## What is only there to look nice: the Decor drawer. The rest is Furniture.
@export var decor := "(?i)^(lamp|desk_lamp|floor_lamp|ceilingFan|plant|potted|vase|rug|pillow|bear$|books$" \
		+ "|cardboard|picture|wall_clock|clock_wall|rack_coats|tea_set|suitcases|wastebin|trashcan|computer|laptop|radio|speaker|television" \
		+ "|toaster|kitchen(Blender|Microwave|CoffeeMachine)|bathroomMirror|typewriter|paper_stack)"
## What goes in which sort of room: a regular expression on the model's name for each. A
## piece may be in several. The drawer opens on the room's own.
@export var sets := {
	"home": "(?i)^(bed|cabinet|sofa|armchair|lounge|nightstand|dresser|fridge|kitchen|bath|toilet|shower" \
			+ "|table|chair(?!_barber|Desk)|side|bookcase|bench|stool_round|washer|dryer|hood|stairs|coat|rack_coats|clothesline" \
			+ "|mail_cabinet|parcel|lamp|floor_lamp|ceiling|plant|potted|vase|rug|pillow|bear|books|picture|wall_clock|clock_wall" \
			+ "|stove|shelf_kitchen|tea_set|suitcases|radio|speaker|television|toaster|trashcan|wastebin|cardboard)",
	"shop": "(?i)(counter|display|register|safe|shelf_(goods|paper)|barber|rack_c|mannequin|can_giant" \
			+ "|parcel|kitchen(Bar|Fridge|CoffeeMachine)|stool|chair_oak|bench|washer|dryer|table_disguise|bathroomSink" \
			+ "|lamp|ceiling|plant|potted|vase|rug|picture|clock|radio|cardboard|wastebin|trashcan|paper_stack)",
	"office": "(?i)(desk|file|mail_cabinet|parcel|board_|door_practice|safe|press_stamp|booth|barrier|bookcase" \
			+ "|chair(?!_barber)|bench|coat|rack_coats|table(?!Cloth)|typewriter|paper|computer|laptop|speaker|lamp|ceiling" \
			+ "|plant|potted|rug|picture|clock|books|cardboard|wastebin|trashcan|kitchenCoffeeMachine)",
	"all": ".",
}
## Things with a top other things can stand on, unless the name also matches surface_not
## or the thing is taller than surface_max_height.
@export var surface := \
		"(?i)table|desk|cabinet|kitchenBar|sideTable|bench|drawer|counter|safe|shelf_goods|display"
@export var surface_not := "upper|Corner|Mirror"
@export var surface_max_height := 1.2
## Things that hang on the back wall at a height: name pattern -> metres above the floor.
@export var wall_heights := {
	"(?i)lampWall|Mirror": 1.7,
	"(?i)upper": 1.5,
	"(?i)ceiling": 2.4,
	"(?i)picture|clock": 1.6,
}
## Things stacked on a surface must leave this much room under the ceiling.
@export var ceiling_gap := 0.3

@export_group("Light")
## Low enough that white cloth and pale floors keep their shades.
@export var sky_energy := 0.36
@export var sun_energy := 0.4

@export_group("Rooms")
## Each room kind's category (home, shop, office, util), as its file says it.
@export var categories := {
	&"small_apartment": "home", &"row_apartment": "home", &"normal_apartment": "home",
	&"cozy_apartment": "home", &"mail": "util", &"laundry": "util", &"corner": "shop",
	&"barber": "shop", &"stationery": "shop", &"clothing": "shop", &"office": "office",
	&"medium_office": "office", &"rep_center": "office", &"secret": "office",
}
## How much lighter than the room kind's colour a wallpaper in that colour is, and how much
## darker the side walls are than the back one.
@export var paper_light := 0.35
@export var side_shade := 0.12
@export var undo_steps := 60

@export_group("View")
## A long lens, from a little to the right and hardly from above: scale D.
@export var view_fov := 24.0
@export var view_yaw := 0.30
## How far from above, with Walls or Decor open, and with Furniture or Floors, when the
## floor has to be seen; and how long it takes to tip from one to the other.
@export var view_pitch_wall := 0.12
@export var view_pitch_floor := 0.349
@export var view_seconds := 0.3
## How far the room turns either way (degrees), and the part before that where it goes slower.
@export var view_widest := 65.0
@export var view_soft := 20.0
## A finger that moved less than so many pixels has tapped.
@export var tap_px := 10.0
## How solid the piece in the hand is before it is put.
@export_range(0.0, 1.0) var trial_solid := 0.6
## The part of its place on the screen a room leaves free.
@export var view_spare := 0.02
## The squares under the picked piece.
@export var squares_good := Color(1.0, 0.86, 0.2, 0.75)
@export var shadow_offset := Vector2(6, 10)
@export var shadow_color := Color(0, 0, 0, 0.24)

@export_group("Screen")
## Where everything goes on a PC, and on a phone lying and standing.
@export var on_desk: DesignerLayout
@export var on_phone_lying: DesignerLayout
@export var on_phone_standing: DesignerLayout
## A window whose shorter side is under this many points is a phone.
@export var phone_under := 500.0
@export var icon_path := "res://assets/ui/icons/%s.svg"
@export var drawer_names: Array[String] = ["Furniture", "Decor", "Walls", "Floors"]
@export var drawer_icons: Array[StringName] = [&"sofa", &"plant", &"paper_roll", &"boards"]
@export var tool_names: Array[String] = ["turn", "one more", "take out", "size"]
@export var tool_icons: Array[StringName] = [&"turn", &"copy", &"bin", &"more"]
@export var file_names: Array[String] = ["Download this room", "Download all rooms", "Load a file", "Clear this room"]
@export var clear_ask := "Really clear it?"
@export var saved_words := "saved"
@export var undo_words := "Undo"
@export var file_words := "Room file"
@export var done_words := "Done"
@export var page_search := "search"
@export var page_color := Color("fbf6ea")
@export var trying := "trying"
## Metres of the room across one swatch.
@export var swatch_metres := 2.8
## One line at the foot of the mat each, until the player has done it once.
@export var hint_take := "Click a piece, then a square on the floor. Or drag it in."
@export var hint_move := "Drag it, or click where it goes."
@export var hint_try := "Rest the hand on one to try it. Click to keep it."
@export var hint_turn := "Drag: turn. Wheel: zoom. Double click: front."

@export_group("Furniture pictures")
## Pixels of one picture, and where it is taken from: a little above, from the front corner.
@export var photo_size := Vector2i(216, 180)
@export var photo_from_degrees := Vector3(-24.0, 32.0, 0.0)
## Lower than this for its width, a piece (a rug) is seen from above.
@export var photo_flat := 0.12
@export var photo_flat_degrees := -64.0
## 1: the piece just fits.
@export var photo_margin := 1.06
@export var photo_sun_degrees := Vector3(-48.0, -28.0, 0.0)
@export var photo_sun_energy := 0.6
@export var photo_ambient := Color(0.93, 0.93, 1.0)
@export var photo_ambient_energy := 0.5

@export_group("Files")
## Where the designer keeps every room between visits (in the browser too).
@export var store_path := "user://trial_room_designs.json"
## Read when there is no such file yet: the rooms made in the Alpha, which goes on with its own.
@export var older_store_path := "user://room_designs.json"
## Room files that ship with the game, one per room: the Artist's.
@export var shipped_folder := "res://data/rooms/designs/"
@export var format := 1


func category_of(id: StringName) -> String:
	return categories.get(id, "home")


## Which of `sets` the drawer opens on in a room.
func set_of(id: StringName) -> String:
	var category := category_of(id)
	return category if sets.has(category) else "home"


func icon(of: StringName) -> Texture2D:
	return load(icon_path % of)


func preset(slot: int) -> float:
	return depth_presets[clampi(slot, 0, depth_presets.size() - 1)]
