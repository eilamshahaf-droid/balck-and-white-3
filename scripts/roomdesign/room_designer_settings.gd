class_name RoomDesignerSettings
extends Resource
## Tunables for the room designer (scenes/room_designer.tscn): the size of a place, the
## furniture on offer and how it is grouped, the colours of the room categories.

@export_group("A place")
## Metres across one bay, up one floor, and from the back wall to the open front.
@export var bay_width := 4.0
## The furniture stands at 1.5 times life size, so this is a ceiling of 2.7 m.
@export var floor_height := 4.0
@export var depth := 4.5
## How close to the back or front wall an item may stand.
@export var wall_margin := 0.25
## Past this far from the middle (metres) an item counts as at the back or at the front.
@export var depth_band := 0.8
## The Back, Mid and Front buttons put an item this deep.
@export var depth_presets: Array[float] = [-1.5, 0.0, 1.5]

@export_group("Furniture")
## The Kenney models are about half of true size (a desk 0.38 m high), and a place is
## 4 x 6 m: every piece is drawn this many times its model size, so a desk stands about
## 1.15 m, a doll's-house scale that reads in the room. An item's own scale is on top of
## it, so files keep metres of the room.
@export var furniture_scale := 3.0
## Small things and wall pieces snap to this many metres.
@export var snap := 0.25
## Furniture on the floor takes whole squares of this many metres (the lines drawn) and
## no two pieces share one.
@export var grid_step := 0.5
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
]
## The Artist's pieces no longer on offer; a room that has one still shows it.
@export var retired_models: Array[StringName] = [&"armchair", &"sofa_two", &"chair_plain"]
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
	&"can_giant": "Giant can",
}
## The group that comes first on every page.
@export var first_group := "handmade"
## Each group is a regular expression on the model's name.
@export var groups := {
	"all": ".",
	"handmade": "^(bed_|sofa_(mustard|navy)|armchair_(red|cream)|chair_oak|table_marble|nightstand|dresser_" \
			+ "|fridge$|lamp_thimble|plant_(monstera|thimble)|vase_|mail_cabinet|desk_oak|counter_shop" \
			+ "|chair_barber|door_practice|board_secret|washer_front|shelf_goods_wood|shelf_files|rack_clothes|barrier_guard" \
			+ "|desk_screens|parcel_pile|mirror_barber|typewriter|paper_stack|mannequin" \
			+ "|board_lesson|shelf_paper|clothesline|can_giant|table_disguise|press_stamp|booth_guard)",
	"beds": "(?i)^bed|bunk",
	"seats": "(?i)chair|sofa|lounge|bench|stool|ottoman",
	"tables": "(?i)table|nightstand|desk|bar|counter",
	"shop": "(?i)counter|display|shelf_goods|register|safe",
	"kitchen": "(?i)kitchen|toaster|hood|fridge|washer|dryer|trashcan",
	"bath": "(?i)bath|toilet|shower|sink",
	"storage": "(?i)cabinet|bookcase|shelf|drawer|dresser|coat|safe",
	"decor": "(?i)lamp|plant|vase|rug|pillow|bear|book|cardboard|picture|clock|wastebin",
	"tech": "(?i)computer|laptop|radio|speaker|keyboard|mouse|television",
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
## Each room kind's category (home, fear, shop, office, util), and each category's colour.
@export var categories := {
	&"family": "home", &"tenement": "home", &"duplex": "home", &"common": "home",
	&"guard": "fear", &"shop": "shop", &"corner": "shop", &"market": "shop", &"stock": "shop",
	&"desks": "office", &"archive": "office", &"vault": "office", &"training": "office",
	&"laundry": "util", &"family_tall": "home", &"laundry_tall": "util",
	&"shop_tall": "shop", &"desks_mirrored": "office", &"archive_wide": "office",
	&"training_down": "office",
	&"mail": "util", &"barber": "shop", &"stationery": "shop", &"clothing": "shop",
	&"office": "office", &"medium_office": "office", &"rep_center": "office", &"secret": "office",
}
## How much lighter than the room kind's colour a wallpaper in that colour is, and how much
## darker the side walls are than the back one.
@export var paper_light := 0.35
@export var side_shade := 0.12
@export var undo_steps := 60

@export_group("Screen")
@export var head_line := "ROOM DESIGNER · TOOL FOR THE STUDIO"
@export var foot_line := "Click a piece, then a floor, or drag it in · R turns · Delete removes · pictures slide along the back wall · drag empty space to look around, wheel to zoom"
@export var page_title := "Furniture catalogue"
@export var page_header := "MAIL ORDER · SPRING EDITION"
@export var page_search := "search furniture"
@export var page_papers := "Walls"
@export var page_floors := "Floors"
@export var page_color := Color("fbf6ea")
## The catalogue page and the buttons' column, from the screen's edges.
@export var page_place := Rect2(36, 44, 440, 44)
@export var page_padding := 24
@export var page_cell := Vector2(120, 162)
@export var page_picture := 90.0

@export_group("Furniture pictures")
## Pixels of one picture, and where it is taken from: a little above, from the front corner.
@export var photo_size := Vector2i(216, 180)
@export var photo_from_degrees := Vector3(-24.0, 32.0, 0.0)
## 1: the piece just fits.
@export var photo_margin := 1.06
@export var photo_sun_degrees := Vector3(-48.0, -28.0, 0.0)
@export var photo_sun_energy := 0.6
@export var photo_ambient := Color(0.93, 0.93, 1.0)
@export var photo_ambient_energy := 0.5
@export var side_width := 280.0
@export var side_margin := 50.0
@export var side_top := 150.0
## Between the page, the room and the buttons.
@export var side_gap := 30.0
@export var room_top := 110.0
@export var room_bottom := 80.0
@export var clear_words := "Clear room"
@export var clear_ask := "Really clear it?"

@export_group("Files")
## Where the designer keeps every room between visits (in the browser too).
@export var store_path := "user://trial_room_designs.json"
## Read when there is no such file yet: the rooms made in the Alpha, which goes on with its own.
@export var older_store_path := "user://room_designs.json"
## Room files that ship with the game, one per room.
@export var shipped_folder := "res://data/rooms/designs/"
## Simple furnishing for the kinds with no design yet.
@export var draft_folder := "res://data/rooms/drafts/"
@export var format := 1


func category_of(id: StringName) -> String:
	return categories.get(id, "home")


func preset(slot: int) -> float:
	return depth_presets[clampi(slot, 0, depth_presets.size() - 1)]
