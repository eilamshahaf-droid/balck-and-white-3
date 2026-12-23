class_name DesignerLayout
extends Resource
## Where everything on the room designer's screen goes, for one shape of screen: a PC, or a
## phone lying or standing. Three of these are in data/room_designer.tres.

## The screen this was drawn for; everything on it grows and shrinks with that.
@export var screen := Vector2i(1600, 900)
## Fingers and not a mouse: nothing waits under the hand, and nothing is smaller than one.
@export var touch := false

@export_group("Drawer")
## The drawer lies along the foot of the screen, not down its left side.
@export var at_foot := false
## From the screen's edges, and how wide it is (high, at the foot), tabs and all.
@export var drawer_margin := 24.0
@export var drawer_size := 392.0
## The tabs stand one under the other beside what is in the drawer, not over it.
@export var tabs_beside := false
@export var tab := Vector2(98, 68)
## Between the edge of the drawer and what is in it.
@export var padding := 14.0
## And round the pieces and swatches in their list.
@export var list_edge := 8

@export_group("In the drawer")
@export var cell := Vector2(110, 150)
@export var cell_columns := 3
@export var cell_gap := 6.0
@export var picture := 92.0
## How high the buttons Home, Shop, Office and All are at least.
@export var set_height := 0.0
@export var swatch := Vector2(164, 142)
@export var swatch_columns := 2
## Under a swatch, for its name and the word "trying".
@export var swatch_foot := 44.0
@export var swatch_gap := Vector2(16, 0)

@export_group("Room")
## The room's place: how far it stays from the drawer, the top, the right and the bottom.
@export var room_left := 28.0
@export var room_top := 100.0
@export var room_right := 30.0
@export var room_bottom := 65.0

@export_group("Head")
@export var title_at := Vector2(30, 24)
## The row of buttons: from the top and the right, and how high.
@export var bar_margin := Vector2(24, 24)
@export var bar_height := 50.0
## One thing on the tag of the picked piece.
@export var tool := Vector2(78, 56)

@export_group("Looks")
## Type variations of the theme.
@export var tab_look := &"DrawerTab"
@export var group_look := &"PageTab"
@export var name_look := &"PageName"
@export var swatch_look := &"SwatchName"
@export var title_look := &"MatMenu"
## How high a line of its list is.
@export var menu_line := 34
@export var button_look := &"BarButton"
@export var done_look := &"BarButtonMain"
@export var tool_look := &"TagTool"
