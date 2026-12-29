extends Node3D
## One complete passenger train. Its three cars share a scene and a paint scheme.

@export var first_number: int
@export var cab_paint: Material

var leaves: Array[Node3D] = []
var gates: Array[StaticBody3D] = []
var last_open := -1.0
var last_side := 0
var last_boarding := false

@onready var cars: Array[Node3D] = [$Car0, $Car1, $Car2]


func _ready() -> void:
	for car in cars:
		for part in car.get_children():
			var tag: String = part.name
			if tag.begins_with("Leaf") or tag.begins_with("Fixed"):
				leaves.append(part)
				part.set_meta("closed", part.position.x)
				var opens_left := (
					tag.begins_with("LeafL") or (tag.begins_with("Fixed") and tag.ends_with("0"))
				)
				part.set_meta("shift", -0.81 if opens_left else 0.81)
			if tag.begins_with("Gate") or tag.begins_with("Back"):
				gates.append(part)


func set_numbers(line: int) -> void:
	for i in cars.size():
		var number := "%04d" % (first_number + 10 * line + i)
		for label: Label3D in cars[i].find_children("Number*", "Label3D", true, false):
			label.text = label.text % number


func open_doors(amount: float, side: int, boarding: bool) -> void:
	if last_side == side and amount == last_open and last_boarding == boarding:
		return
	last_boarding = boarding
	last_side = side
	last_open = amount
	for leaf in leaves:
		leaf.position.x = (
			leaf.get_meta("closed")
			+ leaf.get_meta("shift") * (amount if leaf.position.z * side > 0 else 0.0)
		)
	for gate in gates:
		gate.collision_layer = 0 if gate.position.z * side > 0 and boarding else 1
