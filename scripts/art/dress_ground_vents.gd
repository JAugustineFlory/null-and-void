class_name DressGroundVents
extends RefCounted
## How floor G's ventilation shows in its rooms (GroundVents builds the ducts and
## the grilles you can open): each room's own small floor vents, a ribbon tied to
## every vent that air comes up through, the extract fans in the wet rooms'
## ceilings and the hall's high return grille. No words anywhere.

const DARK := Color(0.14, 0.15, 0.16)


static func all(dress: Node3D) -> void:
	var m := ArtMesh.new()
	for spot: Vector2 in GroundVents.REGISTERS:
		_register(m, Vector3(spot.x, 0.0, spot.y))
		VentRibbon.make(dress, Vector3(spot.x + 0.2, 0.012, spot.y + 0.05), spot.x * 40.0)
	# The grilles over the trunk: a ribbon tied to each one's frame.
	for g in GroundVents.GRILLES:
		VentRibbon.make(dress, Vector3(g[1].x + GroundVents.INNER.x / 2.0 + 0.03, 0.0, g[1].y + 0.3), g[1].x * 40.0)
	# Extract fans: the restrooms and the janitor's closet throw their air outside.
	var h := GroundFloor.BACK_H
	for room: Rect2 in [GroundFloor.MENS, GroundFloor.WOMENS, GroundFloor.JANITOR]:
		var c := GroundFloor.mid(room, h - 0.006)
		m.box(c, Vector3(0.42, 0.012, 0.42), Color(0.86, 0.86, 0.84))
		for i in 5:
			m.box(c + Vector3(0, -0.008, -0.14 + i * 0.07), Vector3(0.34, 0.006, 0.03), DARK)
	# The hall's return: a grille high on its north wall, at the east end.
	var hall := GroundFloor.HALL
	var back := Vector3(hall.end.x - 1.6, 2.55, hall.position.y + 0.106)
	m.box(back, Vector3(0.9, 0.4, 0.012), Color(0.86, 0.86, 0.84))
	for i in 5:
		m.box(back + Vector3(0, -0.14 + i * 0.07, 0.008), Vector3(0.82, 0.03, 0.006), DARK)
	m.commit(ArtProps._node(dress, Vector3.ZERO, 0, "FloorVents"), "Vents", false, 0.5, 0.4)


# A small floor vent: a frame let into the floor, and its slots.
static func _register(m: ArtMesh, pos: Vector3) -> void:
	m.box(pos + Vector3(0, 0.004, 0), Vector3(0.5, 0.008, 0.26), Color(0.55, 0.56, 0.56))
	for i in 5:
		m.box(pos + Vector3(-0.18 + i * 0.09, 0.009, 0), Vector3(0.04, 0.003, 0.2), DARK)
