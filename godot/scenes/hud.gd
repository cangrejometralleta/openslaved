class_name ClubHud
extends CanvasLayer

# Entry warning overlay and live club HUD status.

signal entry_chosen(gentle_mode: bool)
signal touch_enabled

const CARD_WIDTH := 480.0
const CARD_MARGIN := 20.0
const TEXT_PADDING := Vector2(8.0, 3.0)

@onready var _intro: Control = $IntroOverlay
@onready var _top_bar: Control = $TopBar
@onready var _chapter: Label = $TopBar/ChapterLabel
@onready var _timer: Label = $TopBar/TimerLabel
@onready var _hint: Label = $HintLabel
@onready var _card: Control = $IntroOverlay/Card
@onready var _warning: Label = $IntroOverlay/Card/Warning

var hud_visible := true
var touch: TouchControls


func _ready() -> void:
	$IntroOverlay/Card/Buttons/StrobeButton.pressed.connect(func() -> void: choose_entry(false))
	$IntroOverlay/Card/Buttons/GentleButton.pressed.connect(func() -> void: choose_entry(true))
	add_text_backing()
	show_hint(_hint.text)


# Touch laptops keep the mouse layout until someone actually touches the screen.
func _input(event: InputEvent) -> void:
	if touch == null and event is InputEventScreenTouch:
		enable_touch()


func enable_touch() -> void:
	if touch != null:
		return
	touch = TouchControls.new()
	touch.visible = not _intro.visible
	add_child(touch)
	move_child(touch, _intro.get_index())
	_warning.text = TouchHints.translate_hint(_warning.text)

	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint.offset_left = CARD_MARGIN
	_hint.offset_top = 48.0
	_card.grow_vertical = Control.GROW_DIRECTION_BOTH
	for button: Button in $IntroOverlay/Card/Buttons.get_children():
		button.custom_minimum_size.y = 48.0

	get_window().size_changed.connect(fit_touch_screen)
	fit_touch_screen()
	show_hint(_hint.text)
	touch_enabled.emit()


# The project scales from 1280x720, which shrinks text and buttons on phones. Use CSS pixels instead.
func fit_touch_screen() -> void:
	var window := get_window()
	var base := Vector2(window.size) / Vector2(window.content_scale_size)
	window.content_scale_factor = DisplayServer.screen_get_scale() / minf(base.x, base.y)
	var width := Vector2(window.size).x / DisplayServer.screen_get_scale()
	var half := minf(CARD_WIDTH, width - CARD_MARGIN * 2.0) * 0.5
	_card.offset_left = -half
	_card.offset_right = half
	fit_hint()


func toggle_hud_chrome() -> bool:
	hud_visible = not hud_visible
	_top_bar.visible = hud_visible
	fit_hint()
	return hud_visible


func choose_entry(gentle_mode: bool) -> void:
	_intro.visible = false
	if touch != null:
		touch.visible = true
	entry_chosen.emit(gentle_mode)


func show_status(zone: String, gentle_mode: bool, multiplier: int, glasses: int, sips_left: int, elapsed: float) -> void:
	var mode_text := "gentle lights" if gentle_mode else "strobe"
	var drink_text := " · %d glass · %d/%d sips" % [glasses, sips_left, PlayerRules.SIPS_PER_GLASS] if glasses > 0 else ""
	_chapter.text = "%s · %s · x%d%s" % [zone, mode_text, multiplier, drink_text]

	var minutes := int(elapsed) / 60
	var seconds := int(elapsed) % 60
	_timer.text = "%02d:%02d" % [minutes, seconds]


func show_hint(message: String) -> void:
	var text := TouchHints.translate_hint(message) if touch != null else message
	if text == _hint.text and _hint.visible:
		return
	_hint.text = text
	fit_hint()


# Club lights shine right behind the text, so every label sits on a dark panel of its own size.
func add_text_backing() -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(Palette.CLUB_BLACK, 0.8)
	panel.set_corner_radius_all(6)
	panel.content_margin_left = TEXT_PADDING.x
	panel.content_margin_right = TEXT_PADDING.x
	panel.content_margin_top = TEXT_PADDING.y
	panel.content_margin_bottom = TEXT_PADDING.y
	for label: Label in [_chapter, _timer, _hint]:
		label.add_theme_stylebox_override("normal", panel)
	_chapter.size_flags_horizontal = Control.SIZE_EXPAND


# As wide as its text, wrapping only when the screen is narrower.
func fit_hint() -> void:
	_hint.visible = hud_visible and not _hint.text.is_empty()
	var font := _hint.get_theme_font("font")
	var text_width := font.get_string_size(_hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _hint.get_theme_font_size("font_size")).x
	var needed := ceilf(text_width) + TEXT_PADDING.x * 2.0 + 2.0
	var available := get_viewport().get_visible_rect().size.x - CARD_MARGIN * 2.0
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if needed > available else TextServer.AUTOWRAP_OFF
	_hint.anchor_right = 0.0
	_hint.offset_right = _hint.offset_left + minf(needed, available)
	_hint.size.y = 0.0
