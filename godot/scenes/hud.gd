class_name ClubHud
extends CanvasLayer

# Entry warning overlay and live club HUD status.

signal entry_chosen(gentle_mode: bool)
signal touch_enabled

const CARD_WIDTH := 480.0
const CARD_MARGIN := 20.0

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
	_hint.offset_right = -CARD_MARGIN
	_hint.offset_top = 40.0
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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


func toggle_hud_chrome() -> bool:
	hud_visible = not hud_visible
	_top_bar.visible = hud_visible
	_hint.visible = hud_visible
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
	_hint.text = TouchHints.translate_hint(message) if touch != null else message
