class_name QTEDisplay
extends PanelContainer

const QTE_UNIT_SCENE = preload("res://scenes/qte_unit.tscn")

# Node references
@onready var units_container: HBoxContainer = $VBoxContainer/MarginContainer/UnitsContainer
@onready var timer_bar: ColorRect = $VBoxContainer/TimerBar
@onready var vbox: VBoxContainer = $VBoxContainer

# State tracking
var qte_units: Array[QTEUnit] = []
var duration: float = 1.0
var time_left: float = 1.0

# Styles
var base_style: StyleBoxFlat
var success_style: StyleBoxFlat
var failed_style: StyleBoxFlat

func _ready() -> void:
	# Dynamic pivot centering for premium scale bounce animations
	pivot_offset = size / 2.0
	
	# Configure visual frames for the outer QTE box
	setup_styles()
	apply_frame_style(base_style)
	
	# Initial empty state
	timer_bar.custom_minimum_size = Vector2(0, 12)
	timer_bar.color = Color(0.17, 0.11, 0.07, 1.0) # Espresso Brown default for timer bar

func setup_styles() -> void:
	# Main container frame (Cream bg, Espresso brown outline, corner radius 18)
	base_style = StyleBoxFlat.new()
	base_style.bg_color = Color(0.96, 0.949, 0.922, 1.0) # Cream background
	base_style.border_color = Color(0.17, 0.11, 0.07, 1.0) # Espresso Brown outline
	base_style.set_border_width_all(4)
	base_style.set_corner_radius_all(18)
	
	# Success flash frame (Light green bg, Deep Sage Green outline)
	success_style = StyleBoxFlat.new()
	success_style.bg_color = Color(0.91, 0.96, 0.915, 1.0)
	success_style.border_color = Color(0.32, 0.494, 0.365, 1.0)
	success_style.set_border_width_all(5)
	success_style.set_corner_radius_all(18)
	success_style.shadow_color = Color(0.32, 0.494, 0.365, 0.15)
	success_style.shadow_size = 18
	
	# Failed flash frame (Light red bg, Deep Terracotta Red outline)
	failed_style = StyleBoxFlat.new()
	failed_style.bg_color = Color(0.99, 0.92, 0.91, 1.0)
	failed_style.border_color = Color(0.72, 0.333, 0.278, 1.0)
	failed_style.set_border_width_all(5)
	failed_style.set_corner_radius_all(18)
	failed_style.shadow_color = Color(0.72, 0.333, 0.278, 0.15)
	failed_style.shadow_size = 18

func apply_frame_style(style: StyleBoxFlat) -> void:
	add_theme_stylebox_override("panel", style)

# Setup QTE display from a queue data list
func setup_sequence(qte_queue: Array, limit_time: float) -> void:
	# Clear old children immediately from visual container to prevent single-frame layout lag
	for child in units_container.get_children():
		units_container.remove_child(child)
		child.queue_free()
	qte_units.clear()
	
	# Reset frame style to default
	apply_frame_style(base_style)
	
	# Enforce spacing between QTE units at runtime (resilient against tscn editor overwrites)
	units_container.add_theme_constant_override("separation", 40)
	
	duration = limit_time
	time_left = limit_time
	update_timer(limit_time)
	
	# Instantiate QTE units
	for i in range(qte_queue.size()):
		var data = qte_queue[i]
		
		# Instantiate QTE unit
		var qte_node = QTE_UNIT_SCENE.instantiate()
		units_container.add_child(qte_node)
		qte_units.append(qte_node)
		
		# Configure unit from data dictionary
		qte_node.qte_type = data["type"]
		qte_node.target_buttons = data["buttons"]
		if data.has("mash_count"):
			qte_node.mash_required_count = data["mash_count"]
		if data.has("timing_duration"):
			qte_node.timing_duration = data["timing_duration"]
			
		# Setup UI properties
		qte_node.setup_ui()
		
	# Initial active visual index update
	update_active_index(0)

# Sync and update active QTE indexes
func update_active_index(active_index: int) -> void:
	# Update units activation
	for i in range(qte_units.size()):
		if i == active_index:
			qte_units[i].activate()

# Dynamically updates the width of the bottom timer ColorRect
func update_timer(time_remaining: float) -> void:
	time_left = clamp(time_remaining, 0.0, duration)
	var fill_ratio = time_left / duration
	
	# Scale the ColorRect width based on remaining ratio.
	# We read the parent panel size to determine total width.
	# In Godot, PanelContainer size can be read via custom_minimum_size or size.
	var container_width = size.x
	if container_width <= 0:
		container_width = custom_minimum_size.x
	if container_width <= 0:
		container_width = 600.0 # safety fallback
		
	timer_bar.custom_minimum_size.x = container_width * fill_ratio

# Connect resizing to keep the timer bar perfectly synced with panel width
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		update_timer(time_left)

# Play visual success effects (sage green flash, pulse scale)
func play_success_fx() -> void:
	apply_frame_style(success_style)
	
	# Scale pulse
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.05, 1.05), 0.08)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.08)

# Play visual failure effects (terracotta flash, box shake)
func play_failed_fx() -> void:
	apply_frame_style(failed_style)
	
	# Mimic box shake
	var tween = create_tween()
	var original_pos = position
	for k in range(5):
		var offset = Vector2(randf_range(-12, 12), randf_range(-12, 12))
		tween.tween_property(self, "position", original_pos + offset, 0.03)
	tween.tween_property(self, "position", original_pos, 0.03)
