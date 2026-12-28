class_name TouchButton
extends TouchScreenButton

# Labelled on-screen button. TouchScreenButton, unlike Button, works while another finger holds the joystick.

const SIZE := Vector2(72.0, 52.0)
const FONT_SIZE := 14

var caption := ""
var lit := false:
	set(value):
		lit = value
		queue_redraw()


static func make_button(text: String, bound_action: StringName, button_size: Vector2 = SIZE) -> TouchButton:
	var button := TouchButton.new()
	button.caption = text
	var box := RectangleShape2D.new()
	box.size = button_size
	button.shape = box
	button.shape_visible = false
	button.action = bound_action
	button.pressed.connect(button.queue_redraw)
	button.released.connect(button.queue_redraw)
	return button


# Without a texture the touch shape is centred on the origin, so position is the middle of the button.
func read_area() -> Rect2:
	var box := (shape as RectangleShape2D).size
	return Rect2(position - box * 0.5, box)


func _draw() -> void:
	var area := Rect2(read_area().position - position, read_area().size)
	var bright := lit or is_pressed()
	draw_style_box(make_panel(Palette.ACCENT_MINT if bright else Color(Palette.CLUB_BLACK, 0.8), 10), area)
	var font := ThemeDB.fallback_font
	var baseline := (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) * 0.5
	draw_string(font, Vector2(area.position.x, baseline), caption, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, FONT_SIZE, Palette.CLUB_BLACK if bright else Palette.ACCENT_CREAM)


static func make_panel(fill: Color, radius: int) -> StyleBoxFlat:
	var panel := StyleBoxFlat.new()
	panel.bg_color = fill
	panel.border_color = Palette.ACCENT_MINT
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(radius)
	return panel
