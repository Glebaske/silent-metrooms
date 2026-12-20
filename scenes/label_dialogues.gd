extends Label

@export var display_time: float = 3.0
@export var fade_duration: float = 1.0

var _queue: Array[String] = []
var _is_playing: bool = false

func _ready() -> void:
	modulate.a = 0.0 

func start_dialogue(new_phrases: Array[String]) -> void:
	_queue = new_phrases.duplicate()
	if not _is_playing:
		_play_next()

func _play_next() -> void:
	if _queue.is_empty():
		_is_playing = false
		return
	
	_is_playing = true
	text = _queue.pop_front()
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, fade_duration)
	tween.tween_interval(display_time)
	tween.tween_property(self, "modulate:a", 0.0, fade_duration)
	tween.tween_callback(_play_next)
