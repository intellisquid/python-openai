# JRPG Navigation Demo (Godot 4)

A starter Godot 4 project that puts the player on a top-down map and lets them navigate it
tile-by-tile, classic-JRPG-style, using **WASD or the arrow keys**.

## Controls

- **W / ↑** — move up
- **S / ↓** — move down
- **A / ←** — move left
- **D / →** — move right

Movement is grid-based: each key press advances the player exactly one tile, sliding smoothly
into place, the way movement works in traditional JRPGs (Pokémon, early Final Fantasy, etc.)
rather than free-roam pixel movement. You can't cut a new step until the current one finishes,
and walls block movement outright — no bumping past them.

## Running it

Open `godot/` as a project in Godot 4.3+ and press Play (F5). It boots straight into the town
map with the player already placed and controllable — there's no menu in front of it.

## What's here

- **Grid movement** (`scenes/player/Player.gd`) — a `CharacterBody2D` that reads WASD/arrow input
  (bound in code via `InputMap`, so no editor-authored input map is required), tests the next
  tile for a collision before committing to it, and tweens smoothly between tiles.
- **Two connected maps** (`scenes/maps/MapTown.*`, `scenes/maps/MapDungeon.*`) — each map paints
  its own ground tiles and perimeter walls procedurally in `_ready()`, so the layout lives in
  readable GDScript rather than hand-encoded tile data. A door on the town's east wall leads to
  the dungeon; a door on the dungeon's west wall leads back to town, each dropping the player at
  the matching spawn point on the other side.
- **Map switching** (`scenes/Main.gd` + `autoload/Events.gd`) — the world root owns a single
  persistent `Player` and swaps the active map scene in and out of a container node in response
  to a `map_transition_requested` signal, which any `Door` (`scenes/world/Door.gd`) can fire.
- **Collision layers** — Player = layer 1, Walls/Trees = layer 2, Doors = layer 4. The player's
  mask only includes walls (so it physically collides with them); doors only watch for the
  player layer (so only the player triggers a map change).

## Project layout

```
godot/
  project.godot          Entry point, window size, autoloads
  autoload/Events.gd      Global signal bus (map transitions)
  scenes/
    Main.tscn / Main.gd   World root: owns the Player, swaps maps in/out
    player/               Player scene + grid-movement script
    maps/                 MapTown, MapDungeon — procedural layout + hand-placed
                           spawn Markers and Door instances
    world/                Reusable pieces: Wall, Tree, Door (+ two minimal
                           TileSet resources for the ground layer)
  assets/                 Placeholder pixel-art (player, grass, floor, wall,
                           tree, door), generated as flat-color placeholders —
                           swap these for real art whenever you're ready
```

## Extending it

- **Add a map**: create `scenes/maps/MapX.gd`/`.tscn` following the town/dungeon pattern, add it
  to the `MAPS` dictionary in `Main.gd`, and place a `Door` instance pointing at its map id.
  Adding more entries to the `MAPS` dictionary is the intended way to grow the world.
- **Real art**: drop new sprite sheets into `assets/`, point the relevant `Sprite2D.texture` /
  `TileSetAtlasSource.texture` at them. Tile size is a `const TILE_SIZE := 32` in each map script
  and in `Player.gd` — keep them in sync if you change it.
- **NPCs / encounters**: the door pattern (`Area2D` + a signal through `Events`) generalizes well
  to signs, NPC dialogue triggers, or random-encounter zones.

## No audio yet

There's no music or sound effects in this starter — none were ever added, so there's nothing to
restore. The natural hook points, when you're ready:

- An `AudioStreamPlayer` autoload (e.g. `Music`) that each map's `_ready()` tells to crossfade to
  a new track — fits the same pattern `Events`/`Main.gd` already use for map switching.
- An `AudioStreamPlayer2D` on the `Player` for a footstep sound, fired from `_try_step()` in
  `Player.gd` right where a step is accepted.
- An `AudioStreamPlayer2D` on `Door.gd`, played in `_on_body_entered()` before the transition
  fires.

## Verified in the real engine

This was first built in a sandbox with no Godot binary available, so the `.tscn`/`.tres` files
were hand-authored to the Godot 4 text format and initially shipped unverified. Since then it's
been run for real: a headless Godot 4.3.stable was pulled in, used to import the project
(`--headless --import`, zero errors) and to run it with simulated input holding "move right" to
walk the player across the town map and through the door into the dungeon, confirming the player
starts in the right place, moves tile-by-tile without drifting off-grid, and lands exactly on the
matching spawn point after a map transition.

That run did catch one real bug, since fixed: the door's `body_entered` signal fires while the
physics server is mid-flush, and swapping a whole map's colliders in synchronously from there
logged `Can't change this state while flushing queries` errors. `Main._on_map_transition_requested`
now defers the actual swap with `call_deferred` so it happens on the next idle frame instead. A
second run confirmed zero errors from boot through the transition.

`gdformat`/`gdlint` are clean on all scripts, and every `res://` path referenced by a scene or
script resolves to a real file. Still worth a quick first-run in the editor on your end before you
build further on top of this, if only to see it with your own eyes — but it's no longer resting on
hand-authored files that were never actually loaded.
