extends Node
# Настройки игры. Автозагрузка: доступна из любого скрипта как Settings.

const PATH := "user://settings.cfg"
const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440),
]

var music_volume: float = 0.8
var sfx_volume: float = 0.8
var fullscreen: bool = true
var vsync: bool = true
var resolution_index: int = 0


func _ready() -> void:
	load_settings()
	apply_audio()
	apply_video()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	music_volume = clampf(float(config.get_value("audio", "music", music_volume)), 0.0, 1.0)
	sfx_volume = clampf(float(config.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
	fullscreen = bool(config.get_value("video", "fullscreen", fullscreen))
	vsync = bool(config.get_value("video", "vsync", vsync))
	resolution_index = clampi(int(config.get_value("video", "resolution", resolution_index)), 0, RESOLUTIONS.size() - 1)

	# Migrate settings saved by the previous prototype: its default was windowed.
	# New installs start fullscreen, while future user choices are preserved.
	var settings_version := int(config.get_value("meta", "version", 0))
	if settings_version < 2:
		fullscreen = true
		save_settings()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("meta", "version", 2)
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("video", "vsync", vsync)
	config.set_value("video", "resolution", resolution_index)
	config.save(PATH)


func apply_audio() -> void:
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)


func apply_video() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	# Во встроенном окне редактора размер и полный экран менять нельзя.
	if Engine.is_embedded_in_editor():
		return
	var window := get_window()
	if fullscreen:
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = Window.MODE_WINDOWED
		window.size = RESOLUTIONS[resolution_index]
		window.move_to_center()


func _set_bus_volume(bus_name: String, value: float) -> void:
	var bus := AudioServer.get_bus_index(bus_name)
	AudioServer.set_bus_volume_db(bus, linear_to_db(value))
	AudioServer.set_bus_mute(bus, value <= 0.0)
