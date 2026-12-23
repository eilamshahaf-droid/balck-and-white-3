# Artist furniture

Modelled for this game in Blender (own work, CC0), by `tools/blender/build_furniture.py`.
Units are Kenney raw units, origin at the middle of the footprint on the floor, front toward +z,
so they sit beside the Kenney Furniture Kit in the room designer. Each GLB embeds its textures
(a 256 px wood image or a 256 px leaf card with alpha); icons are in `icons/`.
Plants are crossed leaf cards (alpha), not solid shapes.

## The trial's pieces (provisional)

`mail_cabinet`, `desk_oak`, `counter_shop`, `bed_metal`, `chair_barber`, `door_practice`, `board_secret`,
`washer_front`, `shelf_goods_wood`, `shelf_files`, `rack_clothes`, `barrier_guard`, `desk_screens`, `parcel_pile`,
`mirror_barber`, `typewriter`, `paper_stack`, `mannequin`, `board_lesson`, `shelf_paper`, `clothesline`,
`can_giant`, `stove_iron`, `shelf_kitchen`, `clock_wall`, `tea_set`, `radio_old`, `suitcases`, `lamp_table`,
`rug_rag`: the Artist's own
work for the trial of the new economy. Only on its branch until Eilam has seen them.

## Eilam's set

`bed_boucle`, `bed_carved`, `sofa_mustard`, `sofa_navy`, `armchair_red`, `armchair_cream`, `chair_oak`,
`table_marble`, `nightstand`, `dresser_carved`, `dresser_rustic`, `fridge`, `lamp_thimble`,
`plant_monstera`, `plant_thimble`, `vase_blue`: made by Eilam with an image generator and TRELLIS
(AI-generated, for Steam's disclosure), reduced by the Artist with `tools/blender/reduce_furniture.py` and
`finish_furniture.py`. These are at true size in metres; `<model>.place.json` says how each stands in a room.
