class_name UpgradeCard
extends PanelContainer

signal card_pressed

@onready var card_icon: TextureRect = $MarginContainer/VBoxContainer/CardIcon
@onready var card_label: Label = $MarginContainer/VBoxContainer/CardLabel

var normal_style: StyleBoxFlat
var hover_style: StyleBoxFlat
var pressed_style: StyleBoxFlat

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	setup_styles()
	apply_style(normal_style)
	
	gui_input.connect(_on_gui_input)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)

func setup_styles() -> void:
	normal_style = StyleBoxFlat.new()
	normal_style.bg_color = Color(0.96, 0.949, 0.922, 1.0)
	normal_style.border_color = Color(0.05, 0.05, 0.05, 1.0)
	normal_style.set_border_width_all(4)
	normal_style.set_corner_radius_all(18)

	hover_style = StyleBoxFlat.new()
	hover_style.bg_color = Color(0.88, 0.873, 0.843, 1.0)
	hover_style.border_color = Color(0.05, 0.05, 0.05, 1.0)
	hover_style.set_border_width_all(4)
	hover_style.set_corner_radius_all(18)

	pressed_style = StyleBoxFlat.new()
	pressed_style.bg_color = Color(0.80, 0.793, 0.763, 1.0)
	pressed_style.border_color = Color(0.05, 0.05, 0.05, 1.0)
	pressed_style.set_border_width_all(4)
	pressed_style.set_corner_radius_all(18)

func apply_style(style: StyleBoxFlat) -> void:
	add_theme_stylebox_override("panel", style)

# テキストとアイコンを設定する。icon_textureがnullならアイコン非表示。
func setup_card(choice_name: String, choice_desc: String, icon_texture: Texture2D = null) -> void:
	card_label.text = choice_name + "\n\n" + choice_desc
	
	if icon_texture != null:
		card_icon.texture = icon_texture
		card_icon.visible = true
	else:
		card_icon.visible = false

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			apply_style(pressed_style)
		else:
			apply_style(hover_style)
			card_pressed.emit()

func _on_mouse_entered() -> void:
	apply_style(hover_style)

func _on_mouse_exited() -> void:
	apply_style(normal_style)
