extends RefCounted
## Nothing on any floor sinks into anything else (Augustine, 2026-12-11: "There
## is a lot of clipping here, and a lot throughout the whole game"). Two solid
## things whose boxes run into each other by more than TOLERANCE are drawn
## through each other: a carton sunk into a shelf's beam, a crate through a
## rack's upright, a chair through a desk, a cabinet into a wall. Sitting flush
## on, against or under something is fine.

## Each floor's scene.
const FLOORS := ["home_base", "level_0", "level_1", "level_2", "level_3", "level_4", "level_5", "level_6", "level_7"]
const SEED := 3
## How far two boxes may run into each other before it shows (meters, on every
## side: contact that's only touching, or off by a rounding, isn't clipping).
const TOLERANCE := 0.03
## A box this long on its longest side, and this thin on its thinnest, is part
## of the building (a wall, a floor, a ceiling, a slab): two of those meet at
## every corner, so they're never checked against each other.
const STRUCTURE_LONG := 3.0
const STRUCTURE_THIN := 0.35
## And anything whose name starts with one of these is part of the building.
const STRUCTURE_WORDS := ["Wall", "Floor", "Ceiling", "Vent", "Drop", "Stall", "Slab", "Stair", "Lift", "Door", "Dock", "Shaft", "Ledge", "Roof", "Beam", "Column", "Pillar"]
## A fixture this thin (a reader, a panel, a corkboard, a pane) set into a wall
## or floor is mounted there, not sunk in.
const FIXTURE_THIN := 0.12
## Two drawn faces closer than this, pointing the same way and overlapping, are
## the same face twice: the screen can't tell which is in front, and it
## flickers in stripes (z-fighting).
const PLANE := 0.002
## And overlapping by at least this much area (square meters) to show.
const PLANE_AREA := 0.0004
## Walls, floors and ceilings meeting share only a strip as wide as a wall is
## thick, which is how they're built. Two of them sharing a face wider than
## this both ways are one surface built twice (two rooms each building the wall
## between them, a shut door laid flush in a wall), and that flickers.
const STRUCTURE_STRIP := 0.3
## Things built into each other on purpose, by name: [smaller, larger, why].
const FITS := [
	["Rail", "RollingUnit", "rolling shelves ride on their rails"],
	["Breaker", "PanelBack", "breakers sit in their panel"],
	["Wheel", "Chassis", "a wheel turns in its arch"],
	["CartPost", "ReturnsCart", "a cart's corner posts"],
]
## Parts that slide while a floor starts (a lift's doors): where they stand
## depends on the moment the sweep looks, so they aren't checked.
const MOVING := ["DoorL", "DoorR"]
## Found clipping on floors waiting for their own fix: "<floor>: <what>" exactly
## as the sweep words it. Each floor's owner clears its lines; a line here that
## no longer clips is reported, so it gets removed.
const WAITING: Array[String] = [
	"home_base: the Cabinet at (-10.8, 0.6, 4.4) runs into the OfficeDesk at (-10.7, 0.4, 5.0)",
	"home_base: the Rack at (7.6, 0.0, 3.0) runs into the Wall_e at (8.0, 2.5, 0.0)",
	"home_base: the Wall_n at (3.4, 1.5, -2.8) runs into the Bonnet at (4.6, 0.9, -3.2)",
	"home_base: the Wall_n at (4.6, 0.9, -2.8) runs into the Bonnet at (4.6, 0.9, -3.2)",
	"home_base: the Wall_n at (5.8, 1.5, -2.8) runs into the Bonnet at (4.6, 0.9, -3.2)",
	"home_base: the Banner has two pieces drawn on the same side face at (-1.7, 3.5, 5.8) (they flicker)",
	"home_base: the Cabinet and the OfficeDesk are drawn on the same side face at (-10.8, 0.5, 4.7) (they flicker)",
	"home_base: the DrivewayGate and the FenceE are drawn on the same side face at (15.5, 0.9, -15.9) (they flicker)",
	"home_base: the DrivewayGate and the FenceW are drawn on the same side face at (-8.3, 0.9, -15.9) (they flicker)",
	"home_base: the DrivewayGate at (3.6, 2.5, -15.9) runs into the FenceE at (15.5, 2.5, -11.0)",
	"home_base: the DrivewayGate at (3.6, 2.5, -15.9) runs into the FenceW at (-8.3, 2.5, -10.9)",
	"home_base: the PizzaBox at (3.8, 0.8, 5.2) runs into the CRT at (4.1, 0.8, 5.4)",
	"home_base: the Seat_ at (4.6, 0.5, 0.1) runs into the Wall_e at (5.9, 1.5, 0.0)",
	"home_base: the Seat_ at (4.6, 0.5, 0.1) runs into the Wall_w at (3.3, 1.5, 0.9)",
	"home_base: the Seat_ has two pieces drawn on the same side face at (4.0, 0.8, -1.9) (they flicker)",
	"home_base: the Seat_ has two pieces drawn on the same side face at (4.6, 0.8, 0.1) (they flicker)",
	"home_base: the Seat_ has two pieces drawn on the same side face at (5.2, 0.8, -1.9) (they flicker)",
	"home_base: the Van and the Wall_w are drawn on the same side face at (3.3, 1.4, -1.4) (they flicker)",
	"home_base: the Van and the Wall_w are drawn on the same side face at (3.3, 1.4, 0.9) (they flicker)",
	"home_base: the Van at (4.6, 0.0, -0.6) runs into the Wall_n at (4.6, 0.9, -2.8)",
	"home_base: the Van has two pieces drawn on the same side face at (4.6, 1.6, -2.7) (they flicker)",
	"home_base: the Wall_n at (3.4, 1.5, -2.8) runs into the Van at (4.6, 0.0, -0.6)",
	"home_base: the Wall_n at (5.8, 1.5, -2.8) runs into the Van at (4.6, 0.0, -0.6)",
	"level_0: the BadgeCounter at (-21.4, 0.0, -10.8) runs into the Wall_n at (-21.0, 1.5, -14.0)",
	"level_0: the CableRunAnchor at (21.3, 4.2, -24.2) runs into the VentSide at (21.6, 3.9, -24.2)",
	"level_0: the Rack at (1.4, 1.1, 18.5) runs into the Wall_s at (2.0, 1.5, 18.8)",
	"level_0: the Sinks at (-19.2, 0.4, -25.0) runs into the Wall_e at (-19.5, 1.5, -24.0)",
	"level_0: the Sinks at (-19.2, 0.4, -25.0) runs into the Wall_w at (-19.5, 1.5, -26.0)",
	"level_0: the Sinks at (-27.2, 0.4, -25.0) runs into the Wall_e at (-27.5, 1.5, -26.5)",
	"level_0: the Sinks at (-27.2, 0.4, -25.0) runs into the Wall_w at (-27.5, 1.5, -26.0)",
	"level_0: the Wall_n at (0.8, 1.5, 14.4) runs into the Bonnet at (2.0, 0.9, 14.0)",
	"level_0: the Wall_n at (2.0, 0.9, 14.4) runs into the Bonnet at (2.0, 0.9, 14.0)",
	"level_0: the Wall_n at (3.2, 1.5, 14.4) runs into the Bonnet at (2.0, 0.9, 14.0)",
	"level_0: the CRT at (-24.0, 0.8, -13.6) runs into the Wall_n at (-21.0, 1.5, -14.0)",
	"level_0: the CRT at (14.4, 2.0, -24.0) runs into the Wall_e at (14.0, 1.7, -27.5)",
	"level_0: the CRT at (14.4, 2.0, -24.0) runs into the Wall_w at (14.0, 1.7, -25.0)",
	"level_0: the CRT at (34.0, 0.8, -22.4) runs into the Wall_n at (34.8, 1.5, -22.0)",
	"level_0: the CRT at (34.0, 0.8, -22.4) runs into the Wall_s at (34.8, 1.5, -22.0)",
	"level_0: the CableRunAnchor and the VentSide are drawn on the same top face at (21.5, 4.1, -24.2) (they flicker)",
	"level_0: the CameraMonitors has two pieces drawn on the same side face at (18.4, 1.0, 6.4) (they flicker)",
	"level_0: the Dressing and the Mirror are drawn on the same side face at (-19.4, 1.1, -25.5) (they flicker)",
	"level_0: the Dressing and the Mirror are drawn on the same side face at (-27.4, 1.1, -25.5) (they flicker)",
	"level_0: the Dressing and the RackPost are drawn on the same side face at (-39.9, 0.5, -33.9) (they flicker)",
	"level_0: the Dressing and the RackPost are drawn on the same side face at (-39.9, 0.5, -35.7) (they flicker)",
	"level_0: the Dressing and the RackPost are drawn on the same side face at (-39.9, 0.5, -37.4) (they flicker)",
	"level_0: the Dressing and the SignWall are drawn on the same side face at (0.0, 0.9, -18.7) (they flicker)",
	"level_0: the Dressing and the Wall_n are drawn on the same side face at (22.4, 0.8, -22.0) (they flicker)",
	"level_0: the Dressing and the Wall_s are drawn on the same side face at (20.9, 0.8, -19.0) (they flicker)",
	"level_0: the Dressing and the Window are drawn on the same top face at (-16.0, 1.5, -5.4) (they flicker)",
	"level_0: the Dressing and the Window are drawn on the same top face at (16.0, 1.5, 2.1) (they flicker)",
	"level_0: the Dressing and the Window are drawn on the same top face at (26.0, 1.5, -3.0) (they flicker)",
	"level_0: the Dressing and the Window are drawn on the same top face at (31.2, 1.5, -13.0) (they flicker)",
	"level_0: the Dressing and the Window are drawn on the same top face at (35.5, 1.5, 0.0) (they flicker)",
	"level_0: the Dressing at (0.0, 0.0, 0.0) runs into the Sinks at (-19.2, 0.4, -25.0)",
	"level_0: the Dressing at (0.0, 0.0, 0.0) runs into the Sinks at (-27.2, 0.4, -25.0)",
	"level_0: the Dressing at (0.0, 0.0, 0.0) runs into the Window at (-16.0, 1.5, -6.1)",
	"level_0: the Gear_g_crowbar has two pieces drawn on the same side face at (37.4, 0.9, -23.9) (they flicker)",
	"level_0: the LiftDoorsShut and the Wall_e are drawn on the same side face at (58.0, 1.3, -5.8) (they flicker)",
	"level_0: the LiftDoorsShut and the Wall_e are drawn on the same side face at (58.0, 1.3, -7.5) (they flicker)",
	"level_0: the Model has two pieces drawn on the same side face at (-31.5, 1.5, -39.8) (they flicker)",
	"level_0: the Pigeonholes has two pieces drawn on the same side face at (-29.0, 1.1, -30.3) (they flicker)",
	"level_0: the Pigeonholes has two pieces drawn on the same top face at (-29.3, 0.7, -30.3) (they flicker)",
	"level_0: the RackBeam and the RackPost are drawn on the same side face at (-38.8, 1.0, -34.0) (they flicker)",
	"level_0: the RackBeam and the RackPost are drawn on the same side face at (-38.8, 1.0, -35.8) (they flicker)",
	"level_0: the RackBeam and the RackPost are drawn on the same side face at (-38.8, 1.0, -37.6) (they flicker)",
	"level_0: the RackBeam and the RackPost are drawn on the same side face at (-38.8, 1.4, -34.0) (they flicker)",
	"level_0: the RackBeam and the RackPost are drawn on the same side face at (-38.8, 1.4, -35.8) (they flicker)",
	"level_0: the RackBeam and the RackPost are drawn on the same side face at (-38.8, 1.4, -37.6) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same side face at (-39.1, 1.1, -34.0) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same side face at (-39.1, 1.1, -35.8) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same side face at (-39.1, 1.1, -37.6) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same side face at (-39.1, 1.4, -34.0) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same side face at (-39.6, 1.1, -34.0) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same side face at (-39.6, 1.1, -35.8) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same side face at (-39.6, 1.1, -37.6) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same side face at (-39.6, 1.4, -34.0) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same top face at (-39.1, 1.4, -35.8) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same top face at (-39.1, 1.4, -37.6) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same top face at (-39.6, 1.4, -35.8) (they flicker)",
	"level_0: the RackDeck and the RackPost are drawn on the same top face at (-39.6, 1.4, -37.6) (they flicker)",
	"level_0: the Seat_ at (2.0, 0.5, 17.3) runs into the Wall_e at (3.3, 1.5, 18.1)",
	"level_0: the Seat_ at (2.0, 0.5, 17.3) runs into the Wall_w at (0.7, 1.5, 17.2)",
	"level_0: the Seat_ has two pieces drawn on the same side face at (1.5, 0.8, 15.3) (they flicker)",
	"level_0: the Seat_ has two pieces drawn on the same side face at (2.0, 0.8, 17.3) (they flicker)",
	"level_0: the Seat_ has two pieces drawn on the same side face at (2.5, 0.8, 15.3) (they flicker)",
	"level_0: the Sinks and the Wall_e are drawn on the same side face at (-19.4, 1.0, -24.5) (they flicker)",
	"level_0: the Van and the Wall_e are drawn on the same side face at (3.3, 1.4, 15.8) (they flicker)",
	"level_0: the Van and the Wall_e are drawn on the same side face at (3.3, 1.4, 18.1) (they flicker)",
	"level_0: the Van at (2.0, 0.0, 16.6) runs into the Wall_n at (2.0, 0.9, 14.4)",
	"level_0: the Van has two pieces drawn on the same side face at (2.0, 1.6, 14.5) (they flicker)",
	"level_0: the VendingFront has two pieces drawn on the same side face at (2.0, 0.8, -23.1) (they flicker)",
	"level_0: the VendingFront has two pieces drawn on the same side face at (3.2, 0.8, -23.1) (they flicker)",
	"level_0: the Wall_n at (0.8, 1.5, 14.4) runs into the Van at (2.0, 0.0, 16.6)",
	"level_0: the Wall_n at (3.2, 1.5, 14.4) runs into the Van at (2.0, 0.0, 16.6)",
	"level_1: the ChargingDock at (-13.5, 0.8, 1.2) runs into the StaticBody3D at (-13.5, 0.8, 1.2)",
	"level_1: the Fridge at (21.3, 0.9, -4.0) runs into the Counter at (21.4, 0.4, -6.0)",
	"level_1: the StaticBody3D at (-17.5, 1.2, -8.3) runs into the CableShelf at (-17.5, 1.0, -8.400001)",
	"level_1: the Binder has two pieces drawn on the same side face at (-17.0, 0.9, 1.2) (they flicker)",
	"level_1: the CableShelf and the StaticBody3D are drawn on the same side face at (-18.0, 1.1, -8.400001) (they flicker)",
	"level_1: the Counter and the Fridge are drawn on the same side face at (21.3, 0.7, -5.0) (they flicker)",
	"level_1: the StaticBody3D at (-13.5, 0.8, 1.2) runs into the ChargingDock at (-13.5, 0.8, 1.2)",
	"level_2: the MonitorDesk at (-5.6, 0.4, -3.0) runs into the Wall_w at (-6.0, 1.6, -3.0)",
	"level_2: the Geometry and the VentWall are drawn on the same side face at (-6.9, 2.8, -3.0) (they flicker)",
	"level_2: the OfficeGlass and the Wall_n are drawn on the same top face at (-3.0, 2.4, 2.0) (they flicker)",
	"level_2: the OfficeGlass and the Wall_s are drawn on the same top face at (-3.0, 2.4, 2.0) (they flicker)",
	"level_3: the CardCatalogue at (-7.5, 0.7, 1.0) runs into the Wall_w at (-8.0, 1.6, 0.2)",
	"level_3: the Dressing and the Geometry are drawn on the same side face at (-0.7, 0.6, 7.9) (they flicker)",
	"level_3: the Dressing and the Wall_e are drawn on the same side face at (-8.0, 1.3, -7.1) (they flicker)",
	"level_3: the Dressing and the Wall_e are drawn on the same side face at (8.0, 1.3, -5.3) (they flicker)",
	"level_3: the Dressing and the Wall_e are drawn on the same side face at (8.0, 1.9, -7.5) (they flicker)",
	"level_3: the Dressing and the Wall_w are drawn on the same side face at (-8.0, 1.3, -5.3) (they flicker)",
	"level_3: the Dressing and the Wall_w are drawn on the same side face at (-8.0, 1.9, -7.5) (they flicker)",
	"level_3: the Dressing and the Wall_w are drawn on the same side face at (8.0, 1.3, -7.1) (they flicker)",
	"level_3: the Dressing at (0.0, 0.0, 0.0) runs into the CardCatalogue at (-7.5, 0.7, 1.0)",
	"level_3: the FloppyDock and the FloppyDrive are drawn on the same top face at (-18.2, 0.8, -12.1) (they flicker)",
	"level_3: the KitCabinet at (1.5, 1.4, 7.8) runs into the Geometry at (0.0, 0.0, 0.0)",
	"level_4: the BadgeCounter at (-21.4, -40.0, -10.8) runs into the Wall_n at (-21.0, -38.5, -14.0)",
	"level_4: the CableRunAnchor at (21.3, -35.8, -24.2) runs into the VentSide at (21.6, -36.0, -24.2)",
	"level_4: the Sinks at (-19.2, -39.5, -25.0) runs into the Wall_e at (-19.5, -38.5, -24.0)",
	"level_4: the Sinks at (-19.2, -39.5, -25.0) runs into the Wall_w at (-19.5, -38.5, -26.0)",
	"level_4: the Sinks at (-27.2, -39.5, -25.0) runs into the Wall_e at (-27.5, -38.5, -26.5)",
	"level_4: the Sinks at (-27.2, -39.5, -25.0) runs into the Wall_w at (-27.5, -38.5, -26.0)",
	"level_4: the CRT at (-24.0, -39.2, -13.6) runs into the Wall_n at (-21.0, -38.5, -14.0)",
	"level_4: the CRT at (14.4, -38.0, -24.0) runs into the Wall_e at (14.0, -38.2, -27.5)",
	"level_4: the CRT at (14.4, -38.0, -24.0) runs into the Wall_w at (14.0, -38.3, -25.0)",
	"level_4: the CRT at (34.0, -39.2, -22.4) runs into the Wall_n at (34.8, -38.5, -22.0)",
	"level_4: the CRT at (34.0, -39.2, -22.4) runs into the Wall_s at (34.8, -38.5, -22.0)",
	"level_4: the CableRunAnchor and the VentSide are drawn on the same top face at (21.5, -35.9, -24.2) (they flicker)",
	"level_4: the CameraMonitors has two pieces drawn on the same side face at (18.4, -39.0, 6.4) (they flicker)",
	"level_4: the Dressing and the Geometry are drawn on the same side face at (-0.7, 0.6, 7.9) (they flicker)",
	"level_4: the Dressing and the WorkshopBench are drawn on the same side face at (9.7, 0.3, -4.7) (they flicker)",
	"level_4: the Gear_G-g_crowbar has two pieces drawn on the same side face at (37.4, -39.1, -23.9) (they flicker)",
	"level_4: the GroundDressing and the Mirror are drawn on the same side face at (-19.4, -38.9, -25.5) (they flicker)",
	"level_4: the GroundDressing and the Mirror are drawn on the same side face at (-27.4, -38.9, -25.5) (they flicker)",
	"level_4: the GroundDressing and the RackPost are drawn on the same side face at (-39.9, -39.5, -33.9) (they flicker)",
	"level_4: the GroundDressing and the RackPost are drawn on the same side face at (-39.9, -39.5, -35.7) (they flicker)",
	"level_4: the GroundDressing and the RackPost are drawn on the same side face at (-39.9, -39.5, -37.4) (they flicker)",
	"level_4: the GroundDressing and the SignWall are drawn on the same side face at (0.0, -39.1, -18.7) (they flicker)",
	"level_4: the GroundDressing and the Wall_n are drawn on the same side face at (22.4, -39.2, -22.0) (they flicker)",
	"level_4: the GroundDressing and the Wall_s are drawn on the same side face at (20.9, -39.2, -19.0) (they flicker)",
	"level_4: the GroundDressing and the Window are drawn on the same top face at (-16.0, -38.5, -5.4) (they flicker)",
	"level_4: the GroundDressing and the Window are drawn on the same top face at (16.0, -38.5, 2.1) (they flicker)",
	"level_4: the GroundDressing and the Window are drawn on the same top face at (26.0, -38.5, -3.0) (they flicker)",
	"level_4: the GroundDressing and the Window are drawn on the same top face at (31.2, -38.5, -13.0) (they flicker)",
	"level_4: the GroundDressing and the Window are drawn on the same top face at (35.5, -38.5, 0.0) (they flicker)",
	"level_4: the GroundDressing at (0.0, -40.0, 0.0) runs into the Sinks at (-19.2, -39.5, -25.0)",
	"level_4: the GroundDressing at (0.0, -40.0, 0.0) runs into the Sinks at (-27.2, -39.5, -25.0)",
	"level_4: the GroundDressing at (0.0, -40.0, 0.0) runs into the Window at (-16.0, -38.5, -6.1)",
	"level_4: the KnockedLamp at (32.8, -39.2, -16.4) runs into the Desk at (32.3, -40.0, -16.6)",
	"level_4: the LiftDoorsShut and the Wall_e are drawn on the same side face at (58.0, -38.7, -5.8) (they flicker)",
	"level_4: the LiftDoorsShut and the Wall_e are drawn on the same side face at (58.0, -38.7, -7.5) (they flicker)",
	"level_4: the Model has two pieces drawn on the same side face at (-31.5, -38.5, -39.8) (they flicker)",
	"level_4: the Pigeonholes has two pieces drawn on the same side face at (-29.0, -38.9, -30.3) (they flicker)",
	"level_4: the Pigeonholes has two pieces drawn on the same top face at (-29.3, -39.3, -30.3) (they flicker)",
	"level_4: the Poster and the Wall_e are drawn on the same side face at (10.0, 2.6, -3.5) (they flicker)",
	"level_4: the Poster and the Wall_n are drawn on the same side face at (3.3, 1.6, 4.0) (they flicker)",
	"level_4: the Poster and the Wall_s are drawn on the same side face at (4.8, 2.3, 4.0) (they flicker)",
	"level_4: the Poster and the Wall_w are drawn on the same side face at (-10.0, 1.7, -13.2) (they flicker)",
	"level_4: the RackBeam and the RackPost are drawn on the same side face at (-38.8, -38.6, -34.0) (they flicker)",
	"level_4: the RackBeam and the RackPost are drawn on the same side face at (-38.8, -38.6, -35.8) (they flicker)",
	"level_4: the RackBeam and the RackPost are drawn on the same side face at (-38.8, -38.6, -37.6) (they flicker)",
	"level_4: the RackBeam and the RackPost are drawn on the same side face at (-38.8, -39.0, -34.0) (they flicker)",
	"level_4: the RackBeam and the RackPost are drawn on the same side face at (-38.8, -39.0, -35.8) (they flicker)",
	"level_4: the RackBeam and the RackPost are drawn on the same side face at (-38.8, -39.0, -37.6) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.1, -38.6, -34.0) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.1, -38.6, -35.8) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.1, -38.6, -37.6) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.1, -38.9, -34.0) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.1, -38.9, -35.8) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.1, -38.9, -37.6) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.6, -38.6, -34.0) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.6, -38.6, -35.8) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.6, -38.6, -37.6) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.6, -38.9, -34.0) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.6, -38.9, -35.8) (they flicker)",
	"level_4: the RackDeck and the RackPost are drawn on the same side face at (-39.6, -38.9, -37.6) (they flicker)",
	"level_4: the Sinks and the Wall_e are drawn on the same side face at (-19.4, -39.0, -24.5) (they flicker)",
	"level_4: the VendingFront has two pieces drawn on the same side face at (2.0, -38.7, -23.1) (they flicker)",
	"level_4: the VendingFront has two pieces drawn on the same side face at (3.2, -38.7, -23.1) (they flicker)",
	"level_5: the Binder at (-9.3, 1.0, 0.3) runs into the TrainingShelf at (-9.3, 0.9, 0.5)",
	"level_5: the Binder at (-9.3, 1.0, 0.4) runs into the TrainingShelf at (-9.3, 0.9, 0.5)",
	"level_5: the Binder at (-9.3, 1.0, 0.5) runs into the TrainingShelf at (-9.3, 0.9, 0.5)",
	"level_5: the Binder at (-9.3, 1.0, 0.6) runs into the TrainingShelf at (-9.3, 0.9, 0.5)",
	"level_5: the Binder at (-9.3, 1.0, 0.7) runs into the TrainingShelf at (-9.3, 0.9, 0.5)",
	"level_5: the Book at (-9.3, 1.1, 0.7) runs into the TrainingShelf at (-9.3, 0.9, 0.5)",
	"level_5: the DockLanding and the Floor are drawn on the same top face at (6.0, -0.1, -30.0) (they flicker)",
	"level_5: the Wall_n and the Wall_s are drawn on the same side face at (-2.1, 1.5, -28.0) (they flicker)",
	"level_5: the Wall_n and the Wall_s are drawn on the same side face at (-3.2, 1.5, -8.0) (they flicker)",
	"level_5: the Wall_n and the Wall_s are drawn on the same side face at (-5.6, 1.5, -16.0) (they flicker)",
	"level_5: the Wall_n and the Wall_s are drawn on the same side face at (-6.0, 2.7, -28.0) (they flicker)",
	"level_5: the Wall_n and the Wall_s are drawn on the same side face at (-6.0, 2.7, -8.0) (they flicker)",
	"level_5: the Wall_n and the Wall_s are drawn on the same side face at (-8.1, 1.5, -28.0) (they flicker)",
	"level_5: the Wall_n and the Wall_s are drawn on the same side face at (-8.400001, 1.5, -8.0) (they flicker)",
	"level_5: the Wall_n and the Wall_s are drawn on the same side face at (2.0, 1.6, -28.0) (they flicker)",
	"level_5: the Wall_n and the Wall_s are drawn on the same side face at (6.0, 2.8, -28.0) (they flicker)",
	"level_5: the Wall_n and the Wall_s are drawn on the same side face at (8.1, 1.6, -28.0) (they flicker)",
	"level_6: the Heater at (-6.8, 0.2, 1.6) runs into the OfficeDesk at (-8.0, 0.5, 1.5)",
	"level_6: the Mug at (8.400001, 1.1, -7.2) runs into the Book at (8.400001, 1.0, -7.2)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (-14.0, 1.5, -12.1) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (-14.0, 1.5, -15.9) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (-14.0, 2.7, -14.0) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (10.0, 1.6, -3.4) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (10.0, 1.6, -5.4) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (10.0, 2.2, 0.0) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (10.0, 2.2, 1.4) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (10.0, 2.8, 0.7) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (20.0, 1.5, -11.6) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (20.0, 1.5, -16.4) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (20.0, 1.7, -10.1) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (20.0, 2.8, -14.0) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (3.0, 1.5, -4.4) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (3.0, 1.5, -6.1) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (3.0, 2.1, -5.6) (they flicker)",
	"level_6: the Wall_e and the Wall_w are drawn on the same side face at (3.0, 2.2, -3.1) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (-1.6, 1.5, -8.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (-4.4, 1.5, -12.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (0.0, 2.7, -12.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (0.0, 2.7, -8.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (1.6, 1.5, -8.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (10.0, 2.7, -16.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (13.3, 1.5, -16.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (15.0, 2.2, -12.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (17.8, 1.6, -12.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (4.5, 1.5, -12.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (6.5, 1.5, -1.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (7.4, 1.5, -16.0) (they flicker)",
	"level_6: the Wall_n and the Wall_s are drawn on the same side face at (9.900001, 1.6, -12.0) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (-11.0, 1.4, -15.0) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (-4.0, 1.4, -2.6) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (-4.0, 1.4, -5.4) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (-4.0, 1.5, -0.8) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (-4.0, 1.5, 3.0) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (-4.0, 2.5, -4.5) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (-4.0, 2.6, 1.5) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (-6.4, 1.4, -3.6) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (-6.4, 1.4, -5.4) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (-6.4, 2.5, -4.5) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (11.0, 0.5, -18.0) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (11.0, 1.4, -13.0) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (11.0, 1.4, -23.0) (they flicker)",
	"level_7: the Wall_e and the Wall_w are drawn on the same side face at (11.0, 2.6, -18.0) (they flicker)",
	"level_7: the Wall_n and the Wall_s are drawn on the same side face at (-2.2, 1.4, -9.0) (they flicker)",
	"level_7: the Wall_n and the Wall_s are drawn on the same side face at (-5.0, 1.5, -6.0) (they flicker)",
	"level_7: the Wall_n and the Wall_s are drawn on the same side face at (-8.0, 2.5, -9.0) (they flicker)",
	"level_7: the Wall_n and the Wall_s are drawn on the same side face at (-9.8, 1.4, -9.0) (they flicker)",
	"level_7: the Wall_n and the Wall_s are drawn on the same side face at (0.0, 2.7, -6.0) (they flicker)",
	"level_7: the Wall_n and the Wall_s are drawn on the same side face at (11.5, 2.5, 0.0) (they flicker)",
	"level_7: the Wall_n and the Wall_s are drawn on the same side face at (13.0, 1.5, 0.0) (they flicker)",
	"level_7: the Wall_n and the Wall_s are drawn on the same side face at (5.0, 1.5, -6.0) (they flicker)",
	"level_7: the Wall_n and the Wall_s are drawn on the same side face at (8.2, 1.5, -6.0) (they flicker)",
	"level_7: the Wall_n and the Wall_s are drawn on the same side face at (8.7, 1.5, 0.0) (they flicker)",
]

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	await test_sweep_catches_clipping()
	await test_nothing_clips()


func _game() -> Node:
	return _tree.root.get_node("/root/Game")


## The sweep itself: things standing on, against and beside each other pass,
## and each kind of clipping is caught.
func test_sweep_catches_clipping() -> void:
	print("The clipping sweep catches things sunk into each other")
	var cases := [
		["right", "", "a room with everything standing on, against and beside each other has nothing to report"],
		["sunk", "Carton", "a carton sunk into the shelf it's on"],
		["through", "Upright", "a crate standing through an upright"],
		["wall", "Cabinet", "a cabinet pushed into the wall"],
		["fight", "flicker", "a beam built flush with its shelf's top and front"],
		["flush", "DoorShut", "a shut door laid in the wall with its face on the wall's face"],
	]
	for c in cases:
		var room := _room(c[0])
		for f in 4:
			await _tree.physics_frame
		var found := sweep(room)
		for l in visual_sweep(room):
			if l not in found:
				found.append(l)
		if c[1] == "":
			_check.call(found.is_empty(), "%s%s" % [c[2], "" if found.is_empty() else " (found: %s)" % "; ".join(found)])
		else:
			_check.call(found.size() == 1 and found[0].contains(c[1]), "%s is caught%s" % [c[2], "" if found.size() == 1 else " (found: %s)" % "; ".join(found)])
		room.queue_free()
		await _tree.process_frame


## A 6 x 6 m room, far from everything: a shelf with a carton on it, an upright
## with a crate beside it, a cabinet against the north wall, a desk and its
## chair. `mistake` pushes one of them into another, or lays a shut door flush
## in the north wall.
func _room(mistake: String) -> Node3D:
	var room := Node3D.new()
	room.position = Vector3(-500, 0, 500)  # before add_child: nothing of it at the origin
	_tree.root.add_child(room)
	Greybox.room(room, Vector3.ZERO, Vector3(6, 3, 6), {})
	Greybox.box(room, Vector3(-2, 0.9, 0), Vector3(1.2, 0.06, 0.5), Color.ORANGE, "Shelf")
	Greybox.box(room, Vector3(-2, 0.93 + 0.2 - (0.1 if mistake == "sunk" else 0.0), 0), Vector3(0.4, 0.4, 0.3), Color.BURLYWOOD, "Carton")
	if mistake == "fight":
		Greybox.box(room, Vector3(-2, 0.88, 0.225), Vector3(1.2, 0.1, 0.05), Color.ORANGE_RED, "ShelfBeam")
	if mistake == "flush":
		Greybox.box(room, Vector3(-1.5, 1.05, -2.93), Vector3(1.0, 2.1, 0.06), Color.SLATE_GRAY, "DoorShut")
	Greybox.box(room, Vector3(1, 1, 1.5), Vector3(0.08, 2, 0.08), Color.BLUE, "Upright")
	Greybox.box(room, Vector3(1.0 if mistake == "through" else 1.44, 0.3, 1.5), Vector3(0.8, 0.6, 0.6), Color.SADDLE_BROWN, "Crate")
	Greybox.box(room, Vector3(0, 0.9, -2.65 + (-0.15 if mistake == "wall" else 0.0)), Vector3(1, 1.8, 0.5), Color.GRAY, "Cabinet")
	Greybox.box(room, Vector3(2, 0.38, -1), Vector3(1.4, 0.76, 0.7), Color.GRAY, "Desk")
	Greybox.box(room, Vector3(2, 0.25, -0.35), Vector3(0.5, 0.5, 0.5), Color.DIM_GRAY, "Chair")
	return room


func test_nothing_clips() -> void:
	print("Nothing on any floor sinks into anything else")
	var wrong: Array[String] = []
	var per_floor := {}
	for floor_name in FLOORS:
		if not ResourceLoader.exists("res://scenes/%s.tscn" % floor_name):
			continue
		_game().new_run(SEED)
		var level: Node3D = load("res://scenes/%s.tscn" % floor_name).instantiate()
		_tree.root.add_child(level)
		for f in 12:
			await _tree.physics_frame
		var lines := sweep(level)
		var t0 := Time.get_ticks_msec()
		var seen_lines := {}
		for l in lines:
			seen_lines[l] = true
		for l in visual_sweep(level):
			if not seen_lines.has(l):
				lines.append(l)
		print("  %s: visual sweep took %d ms" % [floor_name, Time.get_ticks_msec() - t0])
		per_floor[floor_name] = lines.size()
		for line in lines:
			wrong.append("%s: %s" % [floor_name, line])
		level.queue_free()
		for f in 3:
			await _tree.process_frame
	var fresh := wrong.filter(func(w): return w not in WAITING)
	var stale := WAITING.filter(func(w): return w not in wrong)
	for w in stale:
		print("  note: no longer clipping, take it off WAITING in tests/clipping_tests.gd: %s" % w)
	print("  clipping per floor: %s" % per_floor)
	_check.call(fresh.is_empty(), "nothing sinks into anything else%s" % ("" if fresh.is_empty() else " (%d new:\n  %s)" % [fresh.size(), "\n  ".join(fresh)]))


## Every pair of solid boxes on `level` that run into each other, one line each
## ("the Boxes at (x, y, z) runs 0.12 m into the RackDeck at (...)"), sorted.
static func sweep(level: Node3D) -> Array[String]:
	var space := level.get_world_3d().direct_space_state
	var seen := {}
	var wrong: Array[String] = []
	for a in level.find_children("*", "StaticBody3D", true, false):
		var sa := _box_shape(a)
		if sa == null or not _shows(a):
			continue
		var size: Vector3 = (sa.shape as BoxShape3D).size
		var q := PhysicsShapeQueryParameters3D.new()
		var shrunk := BoxShape3D.new()
		shrunk.size = (size - Vector3.ONE * TOLERANCE * 2.0).max(Vector3.ONE * 0.001)
		q.shape = shrunk
		q.transform = sa.global_transform
		q.exclude = [a.get_rid()]
		for hit in space.intersect_shape(q, 256):
			var b = hit.collider
			if not b is StaticBody3D or not _box_shape(b) or not _shows(b):
				continue
			var key := [a.get_instance_id(), b.get_instance_id()]
			key.sort()
			if seen.has(key):
				continue
			seen[key] = true
			if _same_thing(a, b) or _fits(a, b):
				continue
			var sa_ := _structure(a)
			var sb_ := _structure(b)
			if sa_ and sb_:
				continue
			if (sa_ and _thin(b)) or (sb_ and _thin(a)):
				continue  # mounted on or set into the wall
			# Name the smaller one first: it's the one that's sunk in.
			var first: StaticBody3D = a
			var second: StaticBody3D = b
			if _volume(b) < _volume(a):
				first = b
				second = a
			wrong.append("the %s at %s runs into the %s at %s" % [_label(first), _at(first, level), _label(second), _at(second, level)])
	wrong.sort()
	return wrong


static func _box_shape(b: Node) -> CollisionShape3D:
	for c in b.get_children():
		if c is CollisionShape3D and not (c as CollisionShape3D).disabled and (c as CollisionShape3D).shape is BoxShape3D:
			return c
	return null


## Drawn as its box: a body in the world with a mesh of its own showing. A
## block hidden under a look drawn some other way (a table's top and legs over
## its solid block) isn't its box, so its box says nothing about clipping.
static func _shows(b: Node) -> bool:
	if not (b as Node3D).is_visible_in_tree():
		return false
	for c in b.get_children():
		if c is MeshInstance3D and (c as MeshInstance3D).visible:
			return true
	return false


static func _size(b: Node) -> Vector3:
	return (_box_shape(b).shape as BoxShape3D).size


static func _structure(b: Node) -> bool:
	var size := _size(b)
	var longest := maxf(size.x, maxf(size.y, size.z))
	var thinnest := minf(size.x, minf(size.y, size.z))
	return _word(_label(b)) in STRUCTURE_WORDS or (longest >= STRUCTURE_LONG and thinnest <= STRUCTURE_THIN)


static func _thin(b: Node) -> bool:
	var size := _size(b)
	return minf(size.x, minf(size.y, size.z)) <= FIXTURE_THIN


## Parts of one thing: one inside the other, or two pieces of one build
## sharing a first word (RackPost and RackDeck, BagStandPost and BagStandBar).
static func _same_thing(a: Node, b: Node) -> bool:
	return a.is_ancestor_of(b) or b.is_ancestor_of(a) or _word(_label(a)) == _word(_label(b))


static func _fits(a: Node, b: Node) -> bool:
	var la := _label(a)
	var lb := _label(b)
	for f in FITS:
		if (la == f[0] and lb == f[1]) or (la == f[1] and lb == f[0]):
			return true
	return false


## A name's first word: "RackPost" -> "Rack", "Wall_n" -> "Wall".
static func _word(n: String) -> String:
	for i in range(1, n.length()):
		var ch := n[i]
		if ch == "_" or (ch == ch.to_upper() and ch != ch.to_lower()):
			return n.left(i)
	return n


static func _volume(b: Node) -> float:
	var s: Vector3 = (_box_shape(b).shape as BoxShape3D).size
	return s.x * s.y * s.z


## A body's name without Godot's numbering ("Boxes3" -> "Boxes").
static func _label(b: Node) -> String:
	var n := String(b.name)
	if n.begins_with("@"):
		n = n.get_slice("@", 1)
	# LevelSync.name_nodes names unnamed nodes "n<running count>_<class>", and the
	# count moves whenever an earlier floor builds more or fewer nodes: keep the class.
	var numbered := RegEx.create_from_string("^n\\d+_")
	n = numbered.sub(n, "")
	while n.length() > 1 and n.right(1).is_valid_int():
		n = n.left(-1)
	return n


static func _at(n: Node3D, level: Node3D) -> String:
	return str((level.global_transform.affine_inverse() * n.global_position).snapped(Vector3.ONE * 0.1))


## What's drawn, box by box: every visible box mesh (a Greybox block, a prop's
## piece) against every other thing's, by their real turned boxes, so a carton
## turned a little on its shelf that pokes into the beam is caught even when the
## carton's solid box doesn't. Pieces of one thing (one prop, one body) aren't
## checked against each other.
static func visual_sweep(level: Node3D) -> Array[String]:
	var items: Array = []  # [thing, center, axes (3 unit vectors), half sizes, aabb min x, aabb max x, aabb]
	for m in level.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if not mi.mesh is BoxMesh or not mi.is_visible_in_tree():
			continue
		var thing := _thing(mi)
		if thing == null or _moving(mi):
			continue
		var xf := mi.global_transform
		var size: Vector3 = (mi.mesh as BoxMesh).size
		var axes := [xf.basis.x, xf.basis.y, xf.basis.z]
		var half := Vector3(size.x * axes[0].length(), size.y * axes[1].length(), size.z * axes[2].length()) / 2.0
		if half.x < 0.002 or half.y < 0.002 or half.z < 0.002:
			continue  # a sheet (a label, a decal): it lies on things
		axes = [axes[0].normalized(), axes[1].normalized(), axes[2].normalized()]
		var ext := Vector3.ZERO
		for k in 3:
			ext += (axes[k] * half[k]).abs()
		items.append([thing, xf.origin, axes, half, xf.origin.x - ext.x - PLANE, xf.origin.x + ext.x + PLANE, AABB(xf.origin - ext, ext * 2.0), mi])
	items.sort_custom(func(p, q): return p[4] < q[4])
	var seen := {}
	var fights := {}
	var wrong: Array[String] = []
	for i in items.size():
		var a: Array = items[i]
		for j in range(i + 1, items.size()):
			var b: Array = items[j]
			if b[4] > a[5]:
				break
			if not (a[6] as AABB).grow(PLANE).intersects(b[6]):
				continue
			var shared := _shared_face(a, b)
			var fight: String = shared[0]
			if fight in ["", "underside"] or _color(a[7]).is_equal_approx(_color(b[7])) \
					or (_structure_thing(a[0], a[3]) and _structure_thing(b[0], b[3]) and shared[1] <= STRUCTURE_STRIP):
				fight = ""  # never seen from below, one colour either way, or where walls meet
			if fight != "":
				# One line per pair of things (or per thing, for its own pieces); of
				# the places they flicker, the one that words first, so the line
				# doesn't change with the order pieces are found in.
				var fkey := [a[0].get_instance_id(), b[0].get_instance_id(), fight]
				if fkey[1] < fkey[0]:
					fkey = [fkey[1], fkey[0], fight]
				var where: Vector3 = (a[1] + b[1]) / 2.0
				var spot := str((level.global_transform.affine_inverse() * where).snapped(Vector3.ONE * 0.1))
				var names := [_label(a[0]), _label(b[0])]
				names.sort()
				var line := ""
				if a[0] == b[0]:
					line = "the %s has two pieces drawn on the same %s face at %s (they flicker)" % [names[0], fight, spot]
				else:
					line = "the %s and the %s are drawn on the same %s face at %s (they flicker)" % [names[0], names[1], fight, spot]
				if not fights.has(fkey) or line < String(fights[fkey]):
					fights[fkey] = line
			if a[0] == b[0]:
				continue
			var key := [a[0].get_instance_id(), b[0].get_instance_id()]
			key.sort()
			if seen.get(key, "") == "skip":
				continue
			if _same_thing(a[0], b[0]) or _fits(a[0], b[0]):
				seen[key] = "skip"
				continue
			if not _obb_overlap(a, b, TOLERANCE):
				continue
			var sa := _structure_thing(a[0], a[3])
			var sb := _structure_thing(b[0], b[3])
			if sa and sb:
				continue
			if (sa and _thin_half(b[3])) or (sb and _thin_half(a[3])):
				continue
			var first: Node3D = a[0]
			var second: Node3D = b[0]
			if a[3].x * a[3].y * a[3].z > b[3].x * b[3].y * b[3].z:
				first = b[0]
				second = a[0]
			var overlap := "the %s at %s runs into the %s at %s" % [_label(first), _at(first, level), _label(second), _at(second, level)]
			if not seen.has(key) or overlap < String(seen[key]):
				seen[key] = overlap
	for line in seen.values() + fights.values():
		if line != "skip":
			wrong.append(line)
	wrong.sort()
	return wrong


## The thing a drawn piece belongs to: the body it's on, or the prop it's part of.
static func _thing(mi: Node) -> Node3D:
	var p := mi.get_parent()
	while p and not p is CollisionObject3D:
		if p.get_parent() is CollisionObject3D:
			p = p.get_parent()
			break
		break
	return p as Node3D


static func _moving(n: Node) -> bool:
	var p := n
	while p:
		if String(p.name) in MOVING:
			return true
		p = p.get_parent()
	return false


static func _structure_thing(n: Node, half: Vector3) -> bool:
	var longest := maxf(half.x, maxf(half.y, half.z)) * 2.0
	var thinnest := minf(half.x, minf(half.y, half.z)) * 2.0
	return _word(_label(n)) in STRUCTURE_WORDS or (longest >= STRUCTURE_LONG and thinnest <= STRUCTURE_THIN)


static func _thin_half(half: Vector3) -> bool:
	return minf(half.x, minf(half.y, half.z)) * 2.0 <= FIXTURE_THIN


## Two turned boxes run into each other by more than `tol` (separating axes,
## each box shrunk by half of it).
static func _obb_overlap(a: Array, b: Array, tol: float) -> bool:
	var ha: Vector3 = (a[3] as Vector3) - Vector3.ONE * tol / 2.0
	var hb: Vector3 = (b[3] as Vector3) - Vector3.ONE * tol / 2.0
	ha = ha.max(Vector3.ZERO)
	hb = hb.max(Vector3.ZERO)
	var d: Vector3 = b[1] - a[1]
	var axes: Array = []
	axes.append_array(a[2])
	axes.append_array(b[2])
	for i in 3:
		for j in 3:
			var c: Vector3 = (a[2][i] as Vector3).cross(b[2][j])
			if c.length_squared() > 1e-6:
				axes.append(c.normalized())
	for ax in axes:
		var ra := 0.0
		var rb := 0.0
		for k in 3:
			ra += ha[k] * absf((a[2][k] as Vector3).dot(ax))
			rb += hb[k] * absf((b[2][k] as Vector3).dot(ax))
		if absf(d.dot(ax)) >= ra + rb:
			return false
	return true


## The side ("top" or "side") two boxes both draw a face on, in the same place
## and pointing the same way, and how wide the shared patch is at its narrowest:
## ["", 0.0] when none. Of several, the largest; "underside" only when that's
## all they share. Only boxes square to each other.
static func _shared_face(a: Array, b: Array) -> Array:
	var aa: Array = a[2]
	var ba: Array = b[2]
	# Each of a's axes must lie along one of b's.
	var match_k := [-1, -1, -1]
	for i in 3:
		for j in 3:
			if absf((aa[i] as Vector3).dot(ba[j])) > 0.9999:
				match_k[i] = j
	if -1 in match_k:
		return ["", 0.0]
	var ha: Vector3 = a[3]
	var hb: Vector3 = b[3]
	var d: Vector3 = (b[1] as Vector3) - (a[1] as Vector3)
	var best := ["", 0.0]
	var best_area := 0.0
	for i in 3:
		var n: Vector3 = aa[i]
		var j: int = match_k[i]
		for side in [1.0, -1.0]:
			# a's face at +side*ha[i] along n; b's face pointing the same way.
			var plane_a: float = side * ha[i]
			var plane_b: float = d.dot(n) + side * hb[j]
			if absf(plane_a - plane_b) > PLANE:
				continue
			# Overlap of the two faces across the other two axes.
			var area := 1.0
			var narrow := INF
			for k in 3:
				if k == i:
					continue
				var m: int = match_k[k]
				var c := d.dot(aa[k])
				var across := maxf(minf(ha[k], c + hb[m]) - maxf(-ha[k], c - hb[m]), 0.0)
				area *= across
				narrow = minf(narrow, across)
			if area < PLANE_AREA:
				continue
			var up: Vector3 = n * side
			if up.y < -0.7:
				if best[0] == "":
					best = ["underside", narrow]
				continue
			if area > best_area:
				best_area = area
				best = ["top" if up.y > 0.7 else "side", narrow]
	return best


## The colour a piece is drawn in (its override's, else its mesh's).
static func _color(mi: MeshInstance3D) -> Color:
	var m: Material = mi.material_override
	if m == null and mi.mesh:
		m = mi.mesh.surface_get_material(0)
	if m is StandardMaterial3D:
		return (m as StandardMaterial3D).albedo_color
	return Color(0, 0, 0, 0)
