extends Control

const UI := preload("res://scripts/ui_skin.gd")
signal closed

@onready var music: HSlider = %Music
@onready var sfx: HSlider = %Sfx
@onready var fullscreen: CheckBox = %Fullscreen
@onready var resolution: OptionButton = %Resolution
@onready var vsync: CheckBox = %Vsync
@onready var hint: Label = %Hint
@onready var back_button: Button = %BackButton


func _ready() -> void:
	UI.apply_fonts(self)
	($Center/Panel as PanelContainer).add_theme_stylebox_override("panel", UI.flat_style(Color(UI.DARK, 0.96), 4))
	var title: Label = $Center/Panel/Margin/Box/Title
	title.add_theme_font_override("font", UI.title_font())
	title.add_theme_font_size_override("font_size", 40)
	for size_option in Settings.RESOLUTIONS:
		resolution.add_item("%d × %d" % [size_option.x, size_option.y])
	music.value = Settings.music_volume
	sfx.value = Settings.sfx_volume
	fullscreen.button_pressed = Settings.fullscreen
	vsync.button_pressed = Settings.vsync
	resolution.select(Settings.resolution_index)
	resolution.disabled = Settings.fullscreen
	if Engine.is_embedded_in_editor():
		hint.text = "Игра встроена в редактор: экран и разрешение здесь не меняются"

	music.value_changed.connect(_on_music_changed)
	sfx.value_changed.connect(_on_sfx_changed)
	fullscreen.toggled.connect(_on_fullscreen_toggled)
	vsync.toggled.connect(_on_vsync_toggled)
	resolution.item_selected.connect(_on_resolution_selected)
	back_button.pressed.connect(close)
	back_button.add_theme_font_override("font", UI.title_font())
	back_button.add_theme_font_size_override("font_size", 24)
	back_button.add_theme_color_override("font_color", UI.DARK)
	back_button.add_theme_color_override("font_hover_color", UI.DARK)
	back_button.add_theme_color_override("font_focus_color", UI.DARK)
	back_button.add_theme_stylebox_override("normal", UI.flat_style(UI.GOLD))
	back_button.add_theme_stylebox_override("hover", UI.flat_style(UI.BRIGHT))
	back_button.add_theme_stylebox_override("pressed", UI.flat_style(UI.BRIGHT))
	back_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close()


func close() -> void:
	Settings.save_settings()
	closed.emit()
	queue_free()


func _on_music_changed(value: float) -> void:
	Settings.music_volume = value
	Settings.apply_audio()


func _on_sfx_changed(value: float) -> void:
	Settings.sfx_volume = value
	Settings.apply_audio()


func _on_fullscreen_toggled(pressed: bool) -> void:
	Settings.fullscreen = pressed
	resolution.disabled = pressed
	Settings.apply_video()


func _on_vsync_toggled(pressed: bool) -> void:
	Settings.vsync = pressed
	Settings.apply_video()


func _on_resolution_selected(index: int) -> void:
	Settings.resolution_index = index
	Settings.apply_video()
