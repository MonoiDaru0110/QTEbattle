extends Control

@onready var start_button: Button = $VBoxContainer/StartButton

func _ready() -> void:
	# Connect signals
	start_button.pressed.connect(_on_start_pressed)
	start_button.mouse_entered.connect(_on_start_hover)
	start_button.mouse_exited.connect(_on_start_unhover)
	
	# Make sure pivot_offset is set to center for proper scaling
	start_button.pivot_offset = start_button.custom_minimum_size / 2.0

func _on_start_pressed() -> void:
	# Small bounce click animation, then change scene
	var tween = create_tween()
	tween.tween_property(start_button, "scale", Vector2(0.95, 0.95), 0.05)
	tween.tween_property(start_button, "scale", Vector2(1.05, 1.05), 0.05)
	tween.tween_callback(func():
		get_tree().change_scene_to_file("res://scenes/qte_battle.tscn")
	)

func _on_start_hover() -> void:
	var tween = create_tween()
	tween.tween_property(start_button, "scale", Vector2(1.05, 1.05), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func _on_start_unhover() -> void:
	var tween = create_tween()
	tween.tween_property(start_button, "scale", Vector2(1.0, 1.0), 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
