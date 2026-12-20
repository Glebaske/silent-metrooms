extends Area3D

# Позволяет вписывать список фраз прямо в Инспекторе справа
@export_multiline var phrases: Array[String] = [
	"Первая фраза персонажа...",
	"Вторая фраза, которая появится следом."
]

# Срабатывать ли только один раз за игру
@export var one_shot: bool = true

var _triggered: bool = false

func _ready() -> void:
	# Подключаем сигнал входа тела в зону
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if _triggered and one_shot:
		return
	
	# Проверяем, что вошел именно игрок (убедитесь, что узел игрока называется Player или находится в группе "player")
	if body.name == "Player":
		_triggered = true
		var label = get_tree().current_scene.find_child("Label_dialogues", true, false)
		if label and label.has_method("start_dialogue"):
			label.start_dialogue(phrases)
