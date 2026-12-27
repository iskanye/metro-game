extends Node3D

@export var action_text: String
var seconds := 0.0
var remaining := 0.0


func activate() -> void:
	if remaining <= 0.0:
		remaining = 5.0
		$Sound.play()


func _process(delta: float) -> void:
	var paused := get_tree().paused
	if $Sound.playing and $Sound.stream_paused != paused:
		$Sound.stream_paused = paused
	if not is_visible_in_tree() or paused:
		return
	seconds += delta
	remaining = maxf(0, remaining - delta)
	var age := 5.0 - remaining
	var effect := smoothstep(0.0, 0.35, age) * smoothstep(0.0, 0.9, remaining)
	$Flare.light_energy = effect * 2.8
	match name:
		"Dispatch":
			var tick := mini(10, int(age / 0.28)) if remaining > 0 else int(seconds / 1.65) % 11
			$Signal.position.x = -1.05 + 0.21 * tick
			$Flare.position.x = $Signal.position.x
		"Aquarium":
			feed_fish(age, effect)
		"Flotilla":
			$Ship.position.y = 1.285 + 0.023 * sin(seconds * 1.4)
			$Ship.rotation.z = 0.028 * sin(seconds * 1.12) + effect * 0.035 * sin(age * 5)
			$Flare.position.x = 1.45
		"Minerals":
			$Emerald.rotate_y(delta * (0.17 + effect))
			$Amethyst.rotate_y(delta * effect * 0.75)
			$Copper.rotate_y(-delta * effect * 0.75)
			$Flare.light_energy = 7.0 * effect
			$Flare.position.x = sin(age * 1.95)
		"Belvedere":
			$Crown.rotation.y = TAU * smoothstep(0, 4.7, age)
			$Flare.light_energy = effect * (3.4 + 1.4 * cos(age * 8.0))


func feed_fish(age: float, effect: float) -> void:
	$Food.visible = age < 3.0
	if $Food.visible:
		for grain in $Food.get_children():
			var i: int = grain.get_index()
			grain.position = Vector3(
				0.57 * sin(i * 6.8 + age * 0.34), 2.59 - age * (0.19 + i * 0.013), 0.18 * cos(i)
			)
			grain.visible = age < 1.2 + i * 0.16
	for fish in $School.get_children():
		var i: int = fish.get_index()
		var t := seconds * (0.39 + 0.023 * i) + 1.21 * i
		var swim := Vector3(
			sin(t) * (1.11 + 0.08 * (i % 2)), 1.45 + 0.16 * i + 0.088 * sin(t * 2.19), 0.14 * cos(t)
		)
		var feeding := Vector3(
			0.72 * sin(t * 1.7), 2.37 - (i % 3) * 0.17 + 0.046 * sin(t * 5.0), 0.21 * cos(t * 1.7)
		)
		var old: Vector3 = fish.position
		fish.position = swim.lerp(feeding, effect * smoothstep(0, 1.38, age))
		var velocity: Vector3 = fish.position - old
		if velocity.length_squared() > 0.000000001:
			fish.rotation.y = atan2(-velocity.z, velocity.x)
		fish.rotation.z = sin(t * 3.2) * 0.09
