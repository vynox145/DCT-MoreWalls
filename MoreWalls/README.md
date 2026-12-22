# More Walls

A Data Center Tycoon ModKit mod that adds wall variants to the normal **Walls** tab in the build menu.

## Build-menu entries

- Window wall 2 m
- Door wall 2 m
- Glass partition 1 m
- Window wall 1 m
- Wide doorway
- Window divider 50 cm
- Window divider 25 cm
- Glass wall post
- Glass partition 25 cm
- Panorama glass wall 2 m
- Loft window wall 2 m and 1 m
- High window wall 2 m
- Concrete wall 2 m and 1 m
- Server room wall 2 m and 1 m
- Ventilation wall 2 m
- Hazard wall 2 m
- Server room doorway

The variants are buildables that copy existing game wall definitions, provide their own Blender-designed OBJ models, and use custom square PNG thumbnails in the Walls build menu. All models match the base buildable's footprint and are exported Z-up for the ModKit.

The mod uses the game's actual buildable IDs `HalfWallPost` and `GlassPartition25cm` for the matching extra pieces.

## New in 1.1.0

- See-through glass in every window and glass wall. The tint can be set in the launcher (clear, light blue, dark).
- 11 new walls: panorama glass wall 2 m, loft window wall 2 m and 1 m, high window wall 2 m, concrete wall 2 m and 1 m, server room wall 2 m and 1 m with a glowing light strip, ventilation wall 2 m, hazard wall 2 m, server room doorway.
- Fixed flickering surfaces (z-fighting) on all models, in Blender and in game.
- Buildable IDs of the older walls are unchanged, so saves keep working.

## Notes

More Walls uses ModKit 0.8.4 buildable models. The game keeps the base wall's placement and collision behavior: the door wall 2 m copies a closed wall, so its opening may block the player. Use the doorways to walk through.

## Possible next additions

- Half-height office partitions and server-room walls
- Double doors, fire doors and airlock doors
- Hinged glass doors and garage doors
- Dark, concrete, white, blue and red wall materials
- Wall corners, T-junctions and straight 1 m / 2 m / 4 m pieces
- Roof panels, floor panels and ceiling grates
- Signage, warning stripes and “AUTHORIZED PERSONNEL” labels
- Cable cutouts and overhead cable trays
- Ventilation grilles and cooling vents
- Exterior fences and yard gates
- Rotated/drag-placement preview before placing
- Grid snapping and move/delete tools
- Multiplayer synchronization
