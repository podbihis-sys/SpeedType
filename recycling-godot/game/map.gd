class_name CityMap
# Karte in Zahlen: Straßen, Grundstücke, Parkwege (gleiche Werte wie map.js)
const PITCH := 16.6
const LOT := Vector2(12.2, 13.4)
const COLS := [-15.4, 0.0, 15.4]
const ROWS := 10
const FRONT := 7.8
const PARK_END := 47.6
const TRASH := [Vector2(-5.9, 23.4), Vector2(5.9, 23.4), Vector2(-6.2, 27), Vector2(6.2, 27), Vector2(-5.9, 30.6), Vector2(5.9, 30.6), Vector2(0, 23.2), Vector2(0, 31.2)]
static func lines() -> Array:
	var l := []
	for k in ROWS + 1: l.append(FRONT - k * PITCH)
	l.append(PARK_END); return l
static func lot(i: int) -> Vector3: return Vector3(7.7 if i % 2 else -7.7, 0, -(i / 2) * PITCH)
