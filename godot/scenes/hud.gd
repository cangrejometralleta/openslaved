class_name ClubHud
extends CanvasLayer

# Entry warning overlay and organized club HUD: top room/timer pills, top-center hints, and bottom-center heart.

signal entry_chosen(gentle_mode: bool)
signal touch_enabled

const CARD_WIDTH := 480.0
const CARD_MARGIN := 20.0
const TEXT_PADDING := Vector2(10.0, 4.0)
const HINT_TOP_DESKTOP := 52.0
const HINT_TOP_TOUCH := 48.0
const HEART_BOTTOM_DESKTOP := 16.0
const HEART_BOTTOM_PORTRAIT := 236.0
const HEART_BOTTOM_LANDSCAPE := 18.0
const CALM_HEART_COLOR := Color("#28d8b0")

@onready var _intro: Control = $IntroOverlay
@onready var _top_bar: Control = $TopBar
@onready var _chapter: Label = $TopBar/ChapterLabel
@onready var _timer: Label = $TopBar/TimerLabel
@onready var _hint: Label = $HintLabel
@onready var _card: Control = $IntroOverlay/Card
@onready var _warning: Label = $IntroOverlay/Card/Warning

var hud_visible := true
var touch: TouchControls
var _heartbeat: HudHeart


func _ready() -> void:
	_heartbeat = HudHeart.new()
	_heartbeat.visible = false
	add_child(_heartbeat)
	move_child(_heartbeat, _intro.get_index())
	$IntroOverlay/Card/Buttons/StrobeButton.pressed.connect(func() -> void: choose_entry(false))
	$IntroOverlay/Card/Buttons/GentleButton.pressed.connect(func() -> void: choose_entry(true))
	get_viewport().size_changed.connect(layout_hud)
	add_text_backing()
	layout_hud()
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
	layout_hud()


func layout_hud() -> void:
	var view := get_viewport().get_visible_rect().size
	var bottom_gap := HEART_BOTTOM_DESKTOP
	if touch != null:
		bottom_gap = HEART_BOTTOM_PORTRAIT if view.y >= 460.0 else HEART_BOTTOM_LANDSCAPE
	_heartbeat.position = Vector2(roundf(view.x * 0.5), view.y - bottom_gap)
	fit_hint()


func toggle_hud_chrome() -> bool:
	hud_visible = not hud_visible
	_top_bar.visible = hud_visible
	_heartbeat.visible = hud_visible and not _intro.visible
	fit_hint()
	return hud_visible


func choose_entry(gentle_mode: bool) -> void:
	_intro.visible = false
	_heartbeat.visible = hud_visible
	layout_hud()
	if touch != null:
		touch.visible = true
	entry_chosen.emit(gentle_mode)


func show_status(zone: String, gentle_mode: bool, _multiplier: int, glasses: int, sips_left: int, elapsed: float) -> void:
	var mode_text := "gentle lights" if gentle_mode else "strobe"
	var drink_text := " · %d glass · %d/%d sips" % [glasses, sips_left, PlayerRules.SIPS_PER_GLASS] if glasses > 0 else ""
	_chapter.text = "%s · %s%s" % [zone, mode_text, drink_text]

	var minutes := int(elapsed) / 60
	var seconds := int(elapsed) % 60
	_timer.text = "%02d:%02d" % [minutes, seconds]


func show_heartbeat(
	frame: AudioFrame,
	rhythm: RhythmState,
	elapsed: float,
	dancing: bool,
	chord: Array,
	intense: bool,
	_flash: bool
) -> void:
	var view := HeartbeatState.read_view(frame, rhythm, elapsed, dancing)
	_heartbeat.update_heart(view, chord, intense, touch != null)


func show_hint(message: String) -> void:
	var text := TouchHints.translate_hint(message) if touch != null else message
	if text == _hint.text and _hint.visible == (hud_visible and not text.is_empty()):
		return
	_hint.text = text
	fit_hint()


# Club lights shine right behind the text, so every label sits on a dark panel of its own size.
func add_text_backing() -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(Palette.CLUB_BLACK, 0.82)
	panel.border_color = Color(Palette.ACCENT_CREAM, 0.14)
	panel.set_border_width_all(1)
	panel.set_corner_radius_all(6)
	panel.content_margin_left = TEXT_PADDING.x
	panel.content_margin_right = TEXT_PADDING.x
	panel.content_margin_top = TEXT_PADDING.y
	panel.content_margin_bottom = TEXT_PADDING.y
	for label: Label in [_chapter, _timer, _hint]:
		label.add_theme_stylebox_override("normal", panel)
		label.add_theme_color_override("font_color", Palette.ACCENT_CREAM)
	_heartbeat.apply_backing_panel(panel)
	_chapter.size_flags_horizontal = Control.SIZE_EXPAND
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


# Centered under the top status bar, as wide as its text and wrapping only on narrow screens.
func fit_hint() -> void:
	_hint.visible = hud_visible and not _hint.text.is_empty()
	if not _hint.visible:
		return
	var view_width := get_viewport().get_visible_rect().size.x
	var font := _hint.get_theme_font("font")
	var text_width := font.get_string_size(_hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _hint.get_theme_font_size("font_size")).x
	var needed := ceilf(text_width) + TEXT_PADDING.x * 2.0 + 4.0
	var available := maxf(120.0, view_width - CARD_MARGIN * 2.0)
	var box_width := minf(needed, available)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if needed > available else TextServer.AUTOWRAP_OFF
	_hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	_hint.position = Vector2(roundf((view_width - box_width) * 0.5), HINT_TOP_TOUCH if touch != null else HINT_TOP_DESKTOP)
	_hint.size = Vector2(box_width, 0.0)
