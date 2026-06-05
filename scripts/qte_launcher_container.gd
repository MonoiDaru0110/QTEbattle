class_name QTELauncherContainer
extends Control

const LAUNCHER_SCENE = preload("res://scenes/qte_launcher.tscn")

func _ready() -> void:
	pass # Launchers are added externally via add_launcher()

func add_launcher(qte_index: int) -> void:
	var launcher = LAUNCHER_SCENE.instantiate()
	add_child(launcher)
	launcher.set_qte_type(qte_index)
	
	# Random placement: X: 0~700, Y: 0~10
	var rand_x = randf_range(0.0, 700.0)
	var rand_y = randf_range(0.0, 10.0)
	launcher.position = Vector2(rand_x, rand_y)
