# Environment kit

Hands-on puzzles for alternate routes, gear and secrets (plan: `environment-play.md`, E3-E6).
Code stays every floor's gate: these never replace a query. They may stand in front of a
terminal (find its keyboard), never instead of its puzzle. Teach each piece in the usual
order: found in the world, practiced once safely, then used under pressure.

Every piece is co-op safe on its own: a press goes to the host with what the presser
carries, the host decides, and every machine plays it out. Wire the floor's own reaction
to the piece's signals inside a `sync.event` if it changes shared state beyond the piece.

| Piece | Make it | Signals / state |
| --- | --- | --- |
| Gear on the floor | `GearPickup.make(parent, "fuse", pos)`, or `GearPickup.place(parent, "fuse", [spot_a, spot_b, spot_c], "g_fuse")` for a seeded spot | `picked(peer, item, left)` |
| Roller shutter | `Shutter.make(self, id, pos, size, facing)`; `cycle = Vector2(open_s, shut_s)` to run by itself, or `set_open(bool)` / `open_to(metres)` on every machine | `settled(open)`, `gap()`, `jammed` |
| Gear train | `GearTrain.make(parent, id, pos, facing, drives, starts_jammed, jammed_with)`; `drives` is a Shutter or anything with `openness` and `set_jammed(on, at)` | `jam_changed(jammed, peer)`, `jammed` (enemies read it) |
| Fuse box | `FuseBox.make(parent, id, pos, facing, ["LIGHTS", "STAIR DOOR"], [FuseBox.seeded_blown("g_box", 2)])` | `circuit_changed(circuit, live, peer)`, `is_live(circuit)` |
| Patch panel | `PatchPanel.make(parent, id, pos, facing, ["RM 101", "LOBBY"])`; `required` for the lines that matter | `patched(port, jack, peer)`, `solved`, `is_linked(label)` |
| Stuck thing | `ItemLock.make(parent, id, center, size, "crowbar", use_text, need_text)`; item `""` for a one-time pull anyone can do (a hand chain) | `opened(peer)` |
| Stuck elevator (E9) | `ElevatorStall.attach(elevator, geo, key)`; `arm()` from a `sync.event`, or `when(callable)` for a run choice (its fuse pulled). Needs 5.6 m clear above the car | `stalled_changed(stalled)`, `released_by(how)`; link Movement's pieces with `link_pry(pry_doors)` and `link_hatch_climb(volume)` (rim: `hatch_rim()`, roof: `roof_spot()`) |
| Stuck elevator at its landing (E9, no jump cut) | `ElevatorStall.attach_at_landing(car, geo, key, side)` on the DESTINATION car (the ride in links to it); `arm()` / `when()` as above. A ride in that should stall hands the crew over into the car raised `RISE` (1 m) above its sill, doors shut. Pry: `PryDoors.make(car, stall.pry_spot(), Vector3(0, 0, 1))` (under the car, so it rises with it) + `link_pry`: the doors open on the gap, drop out. Hatch: up, then down the ladder in the shaft bay beside the car (`side` -1 left / +1 right, facing out) to its access door; the release swings it open onto the lobby. Leave free: the lobby wall over `bay_rect()`, the opening in front of the car up to `OPENING_TOP`, `LANDING_CLEAR` m above the sill, lobby floor under the bay. The car stays stuck | `stalled_changed`, `released_by(how)`, `raised` |
| Cabinet door, drawer or lid | `Openable.make(parent, id, "door" / "drawer" / "lid", aim_at, aim, hinge_or_shut_at)`; draw the moving part under `.part`. `ArtProps.filing_cabinet` and floor G's fridge, freezer, locker, plan drawers and key cabinet already have them (`ArtProps.drawers_of(cabinet)`). `locked = true` keeps one shut (no prompt, a rattle); `inside` is reachable only while open; `set_open(bool, at_once)` from a `sync.event`; `retire()` when something else takes the cabinet over (a hiding locker) | `toggled(open, peer)`, `is_open` |
| Drawers or doors on a greybox block | `ArtProps.drawer_fronts(block, face_center, face_size, facing_deg, rows, cols)` / `ArtProps.door_fronts(block, face_center, face_size, facing_deg, cols)`: Openables on one face; the block keeps its collision | as Openable |
| Prop with a use, food and drink | `PropUse.make(parent, id, prop, aim_at, aim)`, `prop` a key in `PropUses.TYPES` (and in `VoiceLines.PROPS` where the crew speak at it): "coffee" (the boss's), "phone", "radio", "punch_clock", "water_cooler", "snack_machine". Each character's line plays once per prop, then only the sound. A source of food or drink holds a count the whole crew shares: `.serves(1, true)` for a single cup (gone once taken), `.serves(3)` for a pot, `.serves(PropUse.seeded_count(key, 0, 5))` for a vending machine. Empty, it offers nothing and says nothing. A drink fills stamina (and +25 health on Normal), a snack gives a quarter of the stamina bar. A row's `costs` takes an item from whoever uses it (coins) | `used_by(peer, crew, took)`, `left`, `last_line` |
| Broken or switched-off terminal | `TerminalRig.attach(terminal, ["power", "keyboard"], fuse_box, "TERMINALS")` | `fixed(part, peer)`, `assembled` |

Rules that come with it:
- **Gear** (`Inventory.GEAR`: keyboard, power cord, fuse, crowbar, fire extinguisher) takes a
  hotbar slot, and a player carries at most four. Full hands swap with what's on the floor.
  Small things (screwdriver, cable, keys) still go in the bag.
- **Words**: every prompt the kit says is in `kit_words.gd`, and item names are in
  `Inventory.ITEMS`. Fuse and patch labels and a lock's two lines come from the floor, and go
  to Augustine word for word like any other text.
- **Seeds**: put gear and faults somewhere new each run with `GearPickup.place`,
  `FuseBox.seeded_blown` and the patch panel's own shuffle, and test across many seeds.
- **Bodies**: a shutter jammed part-way is a crawl gap. Keep any route under one at least
  1.0 m tall, and add the floor to the `bodies` sweep as usual.
- **Sound**: each piece plays its own sound where it is (`KitPiece._sound_for`). The bench's
  sweep (`tests/kit_tests.gd`) checks every piece has one.
- **Power at night**: `TerminalRig.attach(terminal, ["power"])` leaves a terminal switched off
  until someone presses its power button. A terminal with no rig is on.
- **Chairs**: every chair `ArtProps` and `ArtKit` build is sittable (a `Seat`, "Sit down"); `ArtProps.not_sittable(chair)` for one knocked over. `ArtProps.bar_stool(..., sit = false)` where a floor seats the crew itself. Seats join the facing sweep, so turn a stool to face where its sitter looks.
- `tests/kit/kit_bench.tscn` has one of everything, if you want to see them, including floor G's
  roll-up door: a gear jammed with a crowbar, a hand chain enabled once it's freed, lifting the
  door to a 1.0 m gap.
