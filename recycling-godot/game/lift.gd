class_name Lift
extends Node3D
# Gabelstapler: fährt nach Schlüsselbildern [Zeit, x, z, Drehung, Hubhöhe]. 0 = Blick nach +x, PI/2 = nach hinten zur Halle
const REACH := 1.0 # so weit vor der Mitte liegt die Last auf der Gabel
var fork: Node3D
func setup(c: City) -> void:
	c.put("w_lift", self); fork = c.put("w_fork", self); c.blob(self, Vector2(1.9, 1.3), 0.02, 0.45, 0.5)
func pose(x: float, z: float, a: float, up: float) -> void: position = Vector3(x, 0.05, z); rotation.y = a; fork.position.y = up
func run(f: float, l: Array) -> void:
	var i := 1
	while i < l.size() - 1 and f > l[i][0]: i += 1
	var A: Array = l[i - 1]; var B: Array = l[i]; var u := smoothstep(0.0, 1.0, clampf((f - A[0]) / maxf(1e-6, B[0] - A[0]), 0, 1)); pose(lerpf(A[1], B[1], u), lerpf(A[2], B[2], u), lerpf(A[3], B[3], u), lerpf(A[4], B[4], u))
# Ort der Last auf der Gabel, im Raum des Elternknotens
func tip() -> Vector3: return position + Vector3(cos(rotation.y) * REACH, fork.position.y + 0.07, -sin(rotation.y) * REACH)
