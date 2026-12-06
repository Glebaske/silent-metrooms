extends Label

# Сколько секунд текст висит на экране полностью видимым
@export var display_time: float = 3.0
# Сколько секунд текст плавно растворяется
@export var fade_duration: float = 2.0

func _ready() -> void:
	# На старте текст полностью непрозрачный
	modulate.a = 1.0

	var tween := create_tween()
	# 1. Ждём display_time секунд
	tween.tween_interval(display_time)
	# 2. Плавно уводим прозрачность (alpha) в 0
	tween.tween_property(self, "modulate:a", 0.0, fade_duration)
	# 3. Удаляем надпись после исчезновения, чтобы не висела в памяти
	tween.finished.connect(queue_free)
