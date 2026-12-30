extends RefCounted

const NAMES := ["Заводская", "Малахитовая", "Заречье", "Бассейн", "Площадь Мира"]
const SPACING := 2520.0
const TRACK_SPACING := 6.2
const ORIGIN := 2
const POOL := 3
const ISLANDS := [0, 1, 4]
# X is timetable chainage. Y is elevation relative to Заречье, +Z points south.
const STOPS := [
	Vector3(-5040, 9, 120),
	Vector3(-2520, 29, -500),
	Vector3.ZERO,
	Vector3(2520, 7, 395),
	Vector3(5040, 30, -220),
]
const STRAIGHT := 360.0
const WEST_PORTAL := -1060.0
const EAST_PORTAL := 1460.0
# Local S curves, grouped by stretch. Each triple is start X, end X, lateral offset.
# Keep the station throats, service branches, river bridge and portals on their old axes.
const BENDS := [
	[Vector3(-4680, -3800, 42), Vector3(-3800, -2880, -48)],
	[Vector3(-2160, -1100, 64)],
	[Vector3(360, 1320, -52), Vector3(1520, 2160, 23)],
	[Vector3(2880, 3950, -65), Vector3(3950, 4680, 29)],
]
const EAST_SPURS := [-4830.0, -2730.0, -2310.0, -2210.0, 2210.0, 2310.0, 2830.0, 4830.0]
const WEST_SPURS := [-4730.0, -2210.0, 2210.0, 4730.0]


static func station_x(station: int) -> float:
	return STOPS[station].x


static func nearest_station(x: float) -> int:
	return clampi(roundi(x / SPACING) + ORIGIN, 0, NAMES.size() - 1)


static func is_island(station: int) -> bool:
	return station in ISLANDS


static func platform_side(station: int, lane: int) -> int:
	var direction := 1 if lane == 0 else -1
	return -direction if is_island(station) else direction


static func workshop_end(station: int) -> int:
	return -1 if station == 1 else 1


static func point(lane: int, x: float) -> Vector3:
	var station := nearest_station(x)
	var center: Vector3 = STOPS[station]
	var distance := absf(x - center.x)
	var next := station + (1 if x > center.x else -1)
	var result := center
	var separation := TRACK_SPACING
	if distance > STRAIGHT and next >= 0 and next < STOPS.size():
		var span := SPACING - 2.0 * STRAIGHT
		var t := (distance - STRAIGHT) / span
		var target: Vector3 = STOPS[next]
		result = center.lerp(target, smoothstep(0.0, 1.0, t))
		# The eastern tunnel dips under the old town before climbing to the terminus.
		if mini(station, next) == POOL:
			result.y -= 14.0 * sin(PI * t) ** 2
		var slope := (target.z - center.z) * signf(x - center.x) * 6.0 * t * (1.0 - t) / span
		for bend: Vector3 in BENDS[mini(station, next)]:
			if x <= bend.x or x >= bend.y:
				continue
			# sin^4 joins the approach with zero offset, slope and curvature at both ends.
			var rate := PI / (bend.y - bend.x)
			var angle := (x - bend.x) * rate
			var wave := sin(angle)
			result.z += bend.z * wave ** 4
			slope += 4.0 * bend.z * rate * wave ** 3 * cos(angle)
		if lane == 1:
			# Project the perpendicular spacing onto Z using the full tangent.
			separation *= Vector2(1.0, slope).length()
	result.x = x
	if lane == 1:
		result.z -= separation
		if is_island(station):
			result.z -= 12.2 * (1.0 - smoothstep(60.0, 260.0, distance))
	return result


# The chord between the bogies sets the heading and grade of one coach.
static func along(lane: int, x: float) -> Vector3:
	return (point(lane, x + 10) - point(lane, x - 10)) / 20.0


static func orientation(lane: int, x: float) -> Basis:
	var forward := along(lane, x).normalized()
	var across := forward.cross(Vector3.UP).normalized()
	return Basis(forward, across.cross(forward), across)


static func has_spur(lane: int, x: float) -> bool:
	for spur in EAST_SPURS if lane == 0 else WEST_SPURS:
		if absf(x - spur) <= 48:
			return true
	return false
