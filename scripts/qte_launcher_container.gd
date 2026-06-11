class_name QTELauncherContainer
extends Control

const LAUNCHER_SCENE = preload("res://scenes/qte_launcher.tscn")

func _ready() -> void:
	# Set size to zero so the local origin is exactly the center of rotation
	custom_minimum_size = Vector2.ZERO
	size = Vector2.ZERO

func add_launcher(qte_index: int, angle: float, radius: float) -> QTELauncher:
	var launcher = LAUNCHER_SCENE.instantiate()
	add_child(launcher)
	launcher.set_qte_type(qte_index)
	
	# Position at target angle and radius, offset by launcher half-size (64, 64)
	var half_size = Vector2(64, 64) / 2.0
	launcher.position = Vector2(cos(angle), sin(angle)) * radius - half_size
	
	# Rotate launcher so that the top direction points towards local center (0, 0)
	launcher.rotation = angle - PI/2
	
	return launcher
