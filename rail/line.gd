extends RefCounted

const NAMES := ["Заводская", "Малахитовая", "Заречье", "Бассейн", "Площадь Мира"]
const SPACING := 2520.0
const ORIGIN := 2
const ISLANDS := [0, 1, 4]
const EAST_SPURS := [-4830.0, -2730.0, -2210.0, -310.0, 310.0, 2310.0, 2830.0, 4830.0]
const WEST_SPURS := [-4730.0, -2210.0, 2210.0, 4730.0]


static func station_x(station: int) -> float:
	return (station - ORIGIN) * SPACING


static func nearest_station(x: float) -> int:
	return clampi(roundi(x / SPACING) + ORIGIN, 0, NAMES.size() - 1)


static func is_island(station: int) -> bool:
	return station in ISLANDS


static func track_z(lane: int, x: float) -> float:
	if lane == 0:
		return 0.0
	# The westbound track bends around each central hall.
	var gap := INF
	for station in ISLANDS:
		gap = minf(gap, absf(x - station_x(station)))
	return -6.2 - 12.2 * clampf((260.0 - gap) / 200.0, 0.0, 1.0)


static func has_spur(lane: int, x: float) -> bool:
	for spur in EAST_SPURS if lane == 0 else WEST_SPURS:
		if absf(x - spur) <= 48:
			return true
	return false
