extends Node

const AIR_PITCH := [0.83, 0.94, 1.12, 1.04, 0.88]
const Walker := preload("res://player/walker.gd")
const Train := preload("res://rail/schedule.gd")
const RECORDED_STOP := 23.0

var announcement: AudioStreamPlayer

@onready var platforms: Array[AudioStreamPlayer] = [
	$Platform0, $Platform1, $Platform2, $Platform3, $Platform4
]


func _ready() -> void:
	for sound in platforms:
		sound.stream.loop = true
	$Coach.stream.loop = true
	$Arrival.volume_db = -14
	$Air.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	$Air.stream.loop_end = int($Air.stream.get_length() * $Air.stream.mix_rate)
	$Air.volume_db = -26
	$Air.play()


func arrival() -> void:
	if not $Arrival.playing:
		$Arrival.play(RECORDED_STOP - Train.ARRIVAL_LEAD)


func service_warning() -> void:
	if not $Voice.playing:
		_play_announcement($Voice)


func announce(i: int) -> void:
	_play_announcement(get_node("Next%d" % i))


func _play_announcement(voice: AudioStreamPlayer) -> void:
	if announcement:
		announcement.stop()
	announcement = voice
	announcement.play()


func update_mix(dt: float, walker: Walker) -> void:
	# The 18-second field recording would outlast the stop. Keep the train's own sounds.
	if walker.fast_forward() and $Arrival.playing:
		$Arrival.stop()
	$Air.volume_db = -30 if walker.riding else (-21 if walker.track >= 0 else -24)
	$Air.pitch_scale = AIR_PITCH[walker.station]
	var moving := walker.on_moving_train()
	if moving:
		if not $Coach.playing:
			$Coach.play(fmod(47.0 * walker.station, $Coach.stream.get_length()))
		$Coach.volume_linear = 0.64 * walker.riding.speed
	elif $Coach.playing:
		$Coach.stop()
	var distance := absf(walker.local_x())
	for i in platforms.size():
		var sound := platforms[i]
		var level := 0.0
		if i == walker.station and distance < 100 and not moving:
			if not sound.playing:
				sound.play()
			level = 0.19 if walker.riding else 0.42
			if i == 2:
				level *= 0.56
			if walker.local_z() > 15.0 or walker.stair != 0:
				level *= 0.58
			if distance > 60:
				level *= 0.45
		if sound.playing:
			sound.volume_linear = move_toward(sound.volume_linear, level, dt * 0.24)
			if level == 0.0 and sound.volume_linear < 0.001:
				sound.stop()
