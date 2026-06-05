class_name QTEUnit
extends PanelContainer

signal qte_resolved(success: bool)
signal qte_mashed()

enum QTEType { SINGLE, SIMULTANEOUS, TIMING, MASH }
enum Status { PENDING, ACTIVE, SUCCESS, FAILED }

const GROUP_DIR = ["qte_up", "qte_down", "qte_left", "qte_right"]

# Configuration
@export var qte_type: QTEType = QTEType.SINGLE
@export var target_buttons: Array = [] # e.g. ["qte_a"], ["qte_a", "qte_l1"]
@export var timing_duration: float = 1.5 # Time for timing ring to shrink
@export var mash_required_count: int = 5

# State variables
var status: Status = Status.PENDING
var mash_current_count: int = 0
var timing_progress: float = 1.0 # 1.0 (outermost) to 0.0 (center)
var timing_success_min: float = 0.55
var timing_success_max: float = 0.75
var _just_activated: bool = false
var _prev_action_state: Dictionary = {} # Tracks previous pressed state per action for analog trigger support

# Node references
@onready var label_1: Label = $ButtonContainer/Label1
@onready var label_2: Label = $ButtonContainer/Label2

# Styleboxes for different statuses (Empty styleboxes to remove outer card borders)
var style_pending: StyleBox
var style_active: StyleBox
var style_success: StyleBox
var style_failed: StyleBox

func _ready() -> void:
	pivot_offset = size / 2.0
	setup_styles()
	apply_status_style()
	setup_ui()
	
	# Connect to label draw signals to draw custom vector buttons, letters and MASH stacked crescents
	label_1.draw.connect(_on_label_draw.bind(label_1, 0))
	label_2.draw.connect(_on_label_draw.bind(label_2, 1))

func setup_styles() -> void:
	# Completely empty styles for the borderless look
	style_pending = StyleBoxEmpty.new()
	style_active = StyleBoxEmpty.new()
	style_success = StyleBoxEmpty.new()
	style_failed = StyleBoxEmpty.new()

func apply_status_style() -> void:
	match status:
		Status.PENDING:
			add_theme_stylebox_override("panel", style_pending)
			modulate = Color(1.0, 1.0, 1.0, 1.0)
			scale = Vector2(1.0, 1.0)
		Status.ACTIVE:
			add_theme_stylebox_override("panel", style_active)
			modulate = Color(1.0, 1.0, 1.0, 1.0)
			scale = Vector2(1.05, 1.05)
		Status.SUCCESS:
			add_theme_stylebox_override("panel", style_success)
			modulate = Color(1.0, 1.0, 1.0, 1.0)
			scale = Vector2(1.0, 1.0)
		Status.FAILED:
			add_theme_stylebox_override("panel", style_failed)
			modulate = Color(1.0, 1.0, 1.0, 1.0)
			scale = Vector2(1.0, 1.0)
			
	# Redraw for dynamic QTE rendering updates
	if label_1: label_1.queue_redraw()
	if label_2: label_2.queue_redraw()

func apply_button_visual(label: Label, button_name: String) -> void:
	# Reset overrides
	label.remove_theme_stylebox_override("normal")
	label.remove_theme_color_override("font_color")
	label.custom_minimum_size = Vector2(0, 0)
	label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	
	var ui_dark_brown = Color(0.17, 0.11, 0.07, 1.0) # UIこげ茶
	var text_color = ui_dark_brown
	
	if button_name in ["qte_a", "qte_b", "qte_x", "qte_y"]:
		# ABXY button styles (now custom drawn as perfect seamless circles in _on_label_draw)
		var style = StyleBoxEmpty.new()
		style.content_margin_left = 0
		style.content_margin_right = 0
		style.content_margin_top = 0
		style.content_margin_bottom = 3 # Centering correction
		
		label.add_theme_stylebox_override("normal", style)
		label.custom_minimum_size = Vector2(72, 72)
		
		# A: Green, B: Red, X: Blue, Y: Orange-Yellow
		match button_name:
			"qte_a": text_color = Color(0.24, 0.56, 0.31, 1.0) # Green
			"qte_b": text_color = Color(0.78, 0.20, 0.16, 1.0) # Red
			"qte_x": text_color = Color(0.13, 0.45, 0.78, 1.0) # Blue
			"qte_y": text_color = Color(0.90, 0.58, 0.05, 1.0) # Orange-Yellow
			
	elif button_name in ["qte_l1", "qte_r1"]:
		# L1/R1 Bumper styles (now custom drawn as perfect bumpers in _on_label_draw)
		var style = StyleBoxEmpty.new()
		style.content_margin_left = 0
		style.content_margin_right = 0
		style.content_margin_top = 0
		style.content_margin_bottom = 3 # Centering correction
		
		label.add_theme_stylebox_override("normal", style)
		label.custom_minimum_size = Vector2(72, 54)
		text_color = ui_dark_brown
		
	elif button_name in ["qte_l2", "qte_r2"]:
		# L2/R2 Trigger: Background and outlines are custom drawn in _on_label_draw!
		# We just set the size and padding for the text
		label.custom_minimum_size = Vector2(66, 66)
		text_color = ui_dark_brown
		
	else:
		# Direction arrows: We size it to 72x72.
		# Background and block arrows are custom drawn in _on_label_draw!
		label.custom_minimum_size = Vector2(72, 72)
		text_color = ui_dark_brown
		
	label.add_theme_color_override("font_color", text_color)

func setup_ui() -> void:
	# Defensive node retrieval if setup_ui() is called before _ready() resolves @onready variables
	if not label_1:
		label_1 = get_node_or_null("ButtonContainer/Label1")
	if not label_2:
		label_2 = get_node_or_null("ButtonContainer/Label2")
		
	# Hide all sub-UI components by default
	if label_1: label_1.hide()
	if label_2: label_2.hide()
	
	# Determine friendly display names for buttons
	var display_names = []
	for btn in target_buttons:
		display_names.append(get_button_display_name(btn))
		
	match qte_type:
		QTEType.SINGLE:
			label_1.show()
			label_1.text = display_names[0] if display_names.size() > 0 else "?"
			label_1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label_1.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if target_buttons.size() > 0:
				apply_button_visual(label_1, target_buttons[0])
			
		QTEType.SIMULTANEOUS:
			label_1.show()
			label_1.text = display_names[0] if display_names.size() > 0 else "?"
			label_1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label_1.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if target_buttons.size() > 0:
				apply_button_visual(label_1, target_buttons[0])
				
			if display_names.size() > 1:
				label_2.show()
				label_2.text = display_names[1]
				label_2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				label_2.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				if target_buttons.size() > 1:
					apply_button_visual(label_2, target_buttons[1])
				
		QTEType.TIMING:
			label_1.show()
			label_1.text = display_names[0] if display_names.size() > 0 else "?"
			label_1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label_1.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if target_buttons.size() > 0:
				apply_button_visual(label_1, target_buttons[0])
			timing_progress = 1.0
			
		QTEType.MASH:
			label_1.show()
			label_1.text = display_names[0] if display_names.size() > 0 else "?"
			label_1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label_1.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if target_buttons.size() > 0:
				apply_button_visual(label_1, target_buttons[0])
			mash_current_count = mash_required_count
			update_mash_display()
			
	# Post-process labels: if they represent direction keys, triggers, bumpers, or ABXY, clear the text so we draw custom elements instead
	if target_buttons.size() > 0 and (target_buttons[0] in GROUP_DIR or target_buttons[0] in ["qte_l1", "qte_r1", "qte_l2", "qte_r2", "qte_a", "qte_b", "qte_x", "qte_y"]):
		label_1.text = ""
	if target_buttons.size() > 1 and (target_buttons[1] in GROUP_DIR or target_buttons[1] in ["qte_l1", "qte_r1", "qte_l2", "qte_r2", "qte_a", "qte_b", "qte_x", "qte_y"]):
		label_2.text = ""
		
	update_dynamic_width()

func get_button_display_name(action: String) -> String:
	match action:
		"qte_up": return "↑"
		"qte_down": return "↓"
		"qte_left": return "←"
		"qte_right": return "→"
		"qte_a": return "A"
		"qte_b": return "B"
		"qte_x": return "X"
		"qte_y": return "Y"
		"qte_l1": return "L1"
		"qte_l2": return "L2"
		"qte_r1": return "R1"
		"qte_r2": return "R2"
	return action.replace("qte_", "").to_upper()

func update_mash_display() -> void:
	if label_1: label_1.queue_redraw()
	if label_2: label_2.queue_redraw()

# Call to activate the QTE unit
func activate() -> void:
	if status != Status.PENDING:
		return
	status = Status.ACTIVE
	_just_activated = true
	apply_status_style()
	
	if qte_type == QTEType.TIMING:
		timing_progress = 1.0
		if label_1: label_1.queue_redraw()

func _process(delta: float) -> void:
	if status == Status.ACTIVE:
		_just_activated = false
		if qte_type == QTEType.TIMING:
			timing_progress -= delta / timing_duration
			if label_1: label_1.queue_redraw()
			
			# Auto-reset if the circle shrinks all the way to center (overall QTE fails only on timeout)
			if timing_progress <= 0.0:
				timing_progress = 1.0

func _input(event: InputEvent) -> void:
	if status != Status.ACTIVE:
		return
	if _just_activated:
		return
	
	# Use explicit just-pressed detection via state transition.
	# event.is_action_pressed() fires on every analog axis event while L2/R2 is held,
	# so we track the previous state to only trigger on the 0->1 transition.
	for action in target_buttons:
		if event.is_action(action):
			var is_now_pressed: bool = event.is_action_pressed(action)
			var was_pressed: bool = _prev_action_state.get(action, false)
			if is_now_pressed and not was_pressed:
				handle_input_action(action)
				get_viewport().set_input_as_handled()
			_prev_action_state[action] = is_now_pressed

func handle_input_action(pressed_action: String) -> void:
	match qte_type:
		QTEType.SINGLE:
			if pressed_action == target_buttons[0]:
				resolve(true)
			else:
				resolve(false)
				
		QTEType.SIMULTANEOUS:
			# For simultaneous press, we check if all required actions are currently held.
			# Since we are inside the press event of one of the buttons, we check if the other is also held down.
			var all_pressed = true
			for action in target_buttons:
				if not Input.is_action_pressed(action):
					all_pressed = false
					break
			if all_pressed:
				resolve(true)
			# Note: We don't fail immediately on partial press because the player might press them slightly out of sync.
			# The overall QTE sequence timer handles timeout failure.
				
		QTEType.TIMING:
			if pressed_action == target_buttons[0]:
				# Check if the shrinking ring is inside the donut target zone
				if timing_progress >= timing_success_min and timing_progress <= timing_success_max:
					resolve(true)
				else:
					# Bad timing: reset shrinking progress so they can try again, no failure!
					timing_progress = 1.0
					# Quick visual feedback: scale bounce to indicate they tried but missed the window
					var tween = create_tween()
					tween.tween_property(self, "scale", Vector2(0.95, 0.95), 0.05)
					tween.tween_property(self, "scale", Vector2(1.05, 1.05), 0.05)
				
		QTEType.MASH:
			if pressed_action == target_buttons[0]:
				mash_current_count -= 1
				update_mash_display()
				qte_mashed.emit()
				if mash_current_count <= 0:
					resolve(true)
			else:
				# Pressing the wrong button during mash fails it immediately
				resolve(false)

func resolve(success: bool) -> void:
	if status != Status.ACTIVE:
		return
		
	status = Status.SUCCESS if success else Status.FAILED
	apply_status_style()
	
	# Small scale pulse on resolution
	var tween = create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector2(1.08, 1.08), 0.1)
	tween.chain().tween_property(self, "scale", Vector2(1.0, 1.0), 0.1)
	
	qte_resolved.emit(success)



func draw_centered_text_at(label: Label, text_str: String, text_center: Vector2, text_color: Color) -> void:
	var font = label.get_theme_font("font")
	var font_size = label.get_theme_font_size("font_size")
	if font_size <= 0:
		font_size = 42 # fallback
	
	var string_size = font.get_string_size(text_str, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	
	var ascent = font.get_ascent(font_size)
	var descent = font.get_descent(font_size)
	var text_pos = Vector2(
		text_center.x - string_size.x / 2.0,
		text_center.y + (ascent - descent) / 2.0 - 2.0 # baseline correction
	)
	
	label.draw_string(font, text_pos, text_str, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size, text_color)

func draw_button_at(label: Label, btn_name: String, button_center: Vector2, border_c: Color, bg_c: Color, background_only: bool = false) -> void:
	var w = label.custom_minimum_size.x
	var h = label.custom_minimum_size.y
	if w <= 0: w = label.size.x
	if h <= 0: h = label.size.y
	
	var ui_dark_brown = Color(0.17, 0.11, 0.07, 1.0)
	if status == Status.PENDING:
		ui_dark_brown.a = 0.55 # Fade text/symbols when pending
	
	# 1. ABXY buttons (perfect seamless circle)
	if btn_name in ["qte_a", "qte_b", "qte_x", "qte_y"]:
		var radius = (w / 2.0) - 2.0
		label.draw_circle(button_center, radius, bg_c)
		if not background_only:
			label.draw_arc(button_center, radius, 0.0, TAU, 64, border_c, 4.0, true)
			
			var display_name = get_button_display_name(btn_name)
			var text_color = ui_dark_brown
			match btn_name:
				"qte_a": text_color = Color(0.24, 0.56, 0.31, 1.0) # Green
				"qte_b": text_color = Color(0.78, 0.20, 0.16, 1.0) # Red
				"qte_x": text_color = Color(0.13, 0.45, 0.78, 1.0) # Blue
				"qte_y": text_color = Color(0.90, 0.58, 0.05, 1.0) # Orange-Yellow
				
			if status == Status.PENDING:
				text_color.a = 0.55 # Fade ABXY color tags
				
			draw_centered_text_at(label, display_name, button_center, text_color)
		
	# 2. L2/R2 notched triggers
	elif btn_name in ["qte_l2", "qte_r2"]:
		var pts = PackedVector2Array()
		var m = w * 0.045
		var half_w = w / 2.0
		var half_h = h / 2.0
		
		if btn_name == "qte_l2":
			pts.append(button_center + Vector2(-half_w + m, -half_h + m))
			pts.append(button_center + Vector2(half_w - m, -half_h + m))
			pts.append(button_center + Vector2(half_w - m, half_h - m))
			pts.append(button_center + Vector2(0.0, half_h - m))
			pts.append(button_center + Vector2(0.0, half_h * 0.3))
			pts.append(button_center + Vector2(-half_w + m, half_h * 0.3))
		else:
			pts.append(button_center + Vector2(-half_w + m, -half_h + m))
			pts.append(button_center + Vector2(half_w - m, -half_h + m))
			pts.append(button_center + Vector2(half_w - m, half_h * 0.3))
			pts.append(button_center + Vector2(0.0, half_h * 0.3))
			pts.append(button_center + Vector2(0.0, half_h - m))
			pts.append(button_center + Vector2(-half_w + m, half_h - m))
			
		label.draw_polygon(pts, PackedColorArray([bg_c]))
		if not background_only:
			var closed_pts = pts
			closed_pts.append(pts[0])
			label.draw_polyline(closed_pts, border_c, 4.0, true)
			
			var display_name = get_button_display_name(btn_name)
			# Shift text upward: L2/R2 shape has a bottom notch, so visual centroid is above button_center
			var text_pos = button_center - Vector2(0.0, h * 0.15)
			draw_centered_text_at(label, display_name, text_pos, ui_dark_brown)
		
	# 3. L1/R1 bumpers (custom draw stylebox for stacking)
	elif btn_name in ["qte_l1", "qte_r1"]:
		var rect = Rect2(button_center - Vector2(w/2.0, h/2.0), Vector2(w, h))
		var style = StyleBoxFlat.new()
		style.bg_color = bg_c
		style.border_color = border_c
		if background_only:
			style.set_border_width_all(0)
		else:
			style.set_border_width_all(4)
		
		style.corner_radius_top_left = 6
		style.corner_radius_top_right = 6
		style.corner_radius_bottom_left = 6
		style.corner_radius_bottom_right = 6
		
		if btn_name == "qte_l1":
			style.corner_radius_bottom_left = 24
		else:
			style.corner_radius_bottom_right = 24
			
		label.draw_style_box(style, rect)
		if not background_only:
			var display_name = get_button_display_name(btn_name)
			draw_centered_text_at(label, display_name, button_center, ui_dark_brown)
		
	# 4. Direction arrows
	elif btn_name in ["qte_up", "qte_down", "qte_left", "qte_right"]:
		var pts = PackedVector2Array()
		var margin = w * 0.125
		var shaft_offset = w * 0.166
		var mx = button_center.x
		var my = button_center.y
		var half_w = w / 2.0
		var half_h = h / 2.0
		
		match btn_name:
			"qte_up":
				pts.append(Vector2(mx, my - half_h + margin))
				pts.append(Vector2(mx + half_w - margin, my))
				pts.append(Vector2(mx + shaft_offset, my))
				pts.append(Vector2(mx + shaft_offset, my + half_h - margin))
				pts.append(Vector2(mx - shaft_offset, my + half_h - margin))
				pts.append(Vector2(mx - shaft_offset, my))
				pts.append(Vector2(mx - half_w + margin, my))
			"qte_down":
				pts.append(Vector2(mx, my + half_h - margin))
				pts.append(Vector2(mx + half_w - margin, my))
				pts.append(Vector2(mx + shaft_offset, my))
				pts.append(Vector2(mx + shaft_offset, my - half_h + margin))
				pts.append(Vector2(mx - shaft_offset, my - half_h + margin))
				pts.append(Vector2(mx - shaft_offset, my))
				pts.append(Vector2(mx - half_w + margin, my))
			"qte_left":
				pts.append(Vector2(mx - half_w + margin, my))
				pts.append(Vector2(mx, my - half_h + margin))
				pts.append(Vector2(mx, my - shaft_offset))
				pts.append(Vector2(mx + half_w - margin, my - shaft_offset))
				pts.append(Vector2(mx + half_w - margin, my + shaft_offset))
				pts.append(Vector2(mx, my + shaft_offset))
				pts.append(Vector2(mx, my + half_h - margin))
			"qte_right":
				pts.append(Vector2(mx + half_w - margin, my))
				pts.append(Vector2(mx, my - half_h + margin))
				pts.append(Vector2(mx, my - shaft_offset))
				pts.append(Vector2(mx - half_w + margin, my - shaft_offset))
				pts.append(Vector2(mx - half_w + margin, my + shaft_offset))
				pts.append(Vector2(mx, my + shaft_offset))
				pts.append(Vector2(mx, my + half_h - margin))
				
		label.draw_polygon(pts, PackedColorArray([bg_c]))
		if not background_only:
			var closed_pts = pts
			closed_pts.append(pts[0])
			label.draw_polyline(closed_pts, border_c, 4.0, true)

func _on_label_draw(label: Label, button_index: int) -> void:
	if target_buttons.size() <= button_index:
		return
		
	var btn_name = target_buttons[button_index]
	var w = label.size.x
	var h = label.size.y
	
	# Determine colors based on QTE status
	var ui_dark_brown = Color(0.17, 0.11, 0.07, 1.0)
	var border_c = ui_dark_brown
	var bg_c = Color(0.96, 0.949, 0.922, 1.0)
	
	match status:
		Status.PENDING:
			border_c = Color(0.55, 0.45, 0.33, 0.5) # Slightly softer border for pending to make it look faded
			bg_c = Color(0.96, 0.949, 0.922, 1.0) # Keep 100% opaque background!
		Status.ACTIVE:
			border_c = Color(0.835, 0.545, 0.263, 1.0)
			bg_c = Color(1.0, 0.992, 0.969, 1.0)
		Status.SUCCESS:
			border_c = Color(0.32, 0.494, 0.365, 1.0)
			bg_c = Color(0.91, 0.96, 0.915, 1.0)
		Status.FAILED:
			border_c = Color(0.72, 0.333, 0.278, 1.0)
			bg_c = Color(0.99, 0.92, 0.91, 1.0)

	# 1. Custom draw for MASH QTE (draw stacked buttons overlapping based on dynamic depth priority!)
	if qte_type == QTEType.MASH and button_index == 0:
		var shift = w * 0.25 # Overlap shift to the right (18px for 72px width)
		var p = mash_required_count - mash_current_count
		
		# Compute the card-center y in label-local coordinates.
		# This guarantees MASH icons are always at the SAME visual y as SINGLE/TIMING icons,
		# regardless of VBoxContainer/PanelContainer layout structure and MashLabel height.
		var card_center_y_in_label: float
		if label.is_inside_tree() and is_inside_tree():
			var label_offset_y = label.global_position.y - global_position.y
			card_center_y_in_label = (size.y / 2.0) - label_offset_y
		else:
			card_center_y_in_label = h / 2.0
		
		# Generate all button indices
		var indices = []
		for idx in range(mash_required_count):
			indices.append(idx)
			
		# Sort custom: Godot draws from back to front, so we sort indices by priority descending (larger priority = deeper)
		# Priority P(idx):
		# - if idx < p (already pressed): P(idx) = N - idx
		# - if idx >= p (yet to press): P(idx) = idx - p + 1
		indices.sort_custom(func(a, b):
			var pri_a = (mash_required_count - a) if a < p else (a - p + 1)
			var pri_b = (mash_required_count - b) if b < p else (b - p + 1)
			return pri_a > pri_b
		)
		
		for i in indices:
			var offset_x = (i - (mash_required_count - 1) / 2.0) * shift
			var button_center = Vector2(w / 2.0 + offset_x, card_center_y_in_label)
			
			var current_border_c = border_c
			var current_bg_c = bg_c
			
			# Visual premium feedback: already mashed/cleared buttons (i < p) turn into success colors (Sage Green)
			# and slide back into the background, while the active remaining ones stay caramel/cream!
			if i < p and status == Status.ACTIVE:
				current_border_c = Color(0.32, 0.494, 0.365, 1.0) # Sage Green border
				current_bg_c = Color(0.91, 0.96, 0.915, 1.0) # Light green bg
				
			draw_button_at(label, btn_name, button_center, current_border_c, current_bg_c, false)
			
	# 2. Custom draw for TIMING or standard QTEs
	else:
		var button_center = Vector2(w / 2.0, h / 2.0)
		draw_button_at(label, btn_name, button_center, border_c, bg_c)
		
		# Draw Timing concentric halo ring if it is a TIMING QTE
		if qte_type == QTEType.TIMING:
			var max_radius = w * 0.9
			
			# Draw Target Donut Zone
			var donut_bg_color = Color(0.85, 0.75, 0.65, 0.25)
			var donut_border_color = Color(0.55, 0.45, 0.33, 0.4)
			var ring_color = Color(0.29, 0.208, 0.145, 0.8)
			
			if status == Status.PENDING:
				donut_bg_color.a *= 0.3
				donut_border_color.a *= 0.3
				ring_color.a *= 0.3
			elif status == Status.SUCCESS:
				ring_color = Color(0.32, 0.494, 0.365, 1.0)
			elif status == Status.FAILED:
				ring_color = Color(0.72, 0.333, 0.278, 1.0)
			
			var donut_min_r = max_radius * timing_success_min
			var donut_max_r = max_radius * timing_success_max
			var donut_mid_r = (donut_min_r + donut_max_r) / 2.0
			var donut_width = donut_max_r - donut_min_r
			
			label.draw_arc(button_center, donut_mid_r, 0.0, TAU, 64, donut_bg_color, donut_width, true)
			label.draw_arc(button_center, donut_min_r, 0.0, TAU, 64, donut_border_color, 1.0, true)
			label.draw_arc(button_center, donut_max_r, 0.0, TAU, 64, donut_border_color, 1.0, true)
			
			# Draw Shrinking Ring
			if status == Status.ACTIVE:
				if timing_progress >= timing_success_min and timing_progress <= timing_success_max:
					ring_color = Color(0.835, 0.545, 0.263, 1.0)
				else:
					ring_color = Color(0.29, 0.208, 0.145, 0.7)
				
			var current_radius = max_radius * timing_progress
			if current_radius > 1.0:
				label.draw_arc(button_center, current_radius, 0.0, TAU, 64, ring_color, 3.0, true)

func get_button_width(btn_name: String) -> float:
	if btn_name in ["qte_a", "qte_b", "qte_x", "qte_y"]:
		return 72.0
	elif btn_name in ["qte_l1", "qte_r1"]:
		return 72.0
	elif btn_name in ["qte_l2", "qte_r2"]:
		return 66.0
	else:
		return 72.0 # Direction arrows

func update_dynamic_width() -> void:
	var target_w = 140.0 # Default fallback
	
	var btn1_w = 72.0
	if target_buttons.size() > 0:
		btn1_w = get_button_width(target_buttons[0])
		
	match qte_type:
		QTEType.SINGLE:
			target_w = btn1_w
			
		QTEType.SIMULTANEOUS:
			var btn2_w = 72.0
			if target_buttons.size() > 1:
				btn2_w = get_button_width(target_buttons[1])
			target_w = max(btn1_w, btn2_w)
			
		QTEType.TIMING:
			target_w = btn1_w * 1.8
			
		QTEType.MASH:
			var shift = btn1_w * 0.25
			target_w = btn1_w + shift * (mash_required_count - 1)
			
	custom_minimum_size.x = target_w
	pivot_offset = Vector2(custom_minimum_size.x / 2.0, custom_minimum_size.y / 2.0)
