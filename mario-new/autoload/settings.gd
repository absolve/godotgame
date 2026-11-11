extends Node

signal settingsLoaded
signal settingsSaved

const FILE_NAME: String = "settings.cfg"
const SECTION_INPUT: String = "input"
const SECTION_DISPLAY: String = "display"
const SECTION_AUDIO: String = "audio"
const SECTION_META: String = "meta"
const CONFIGURABLE_BUSES: Array[String] = ["Master", "bgm", "sfx"]
## 键位方案设计版本：改默认映射后 +1，旧版存档的按键绑定将失效重存（§2.2 键位重设计）
const INPUT_SCHEME_VERSION: int = 2

var defaultInput: Dictionary = {}
var inputActions: Array[StringName] = []
var fullscreen: bool = false
var busVolumes: Dictionary = {
	"Master": 1.0,
	"bgm": 1.0,
	"sfx": 1.0,
}


func _ready() -> void:
	captureDefaults()
	loadAll()


func getConfigPath() -> String:
	if OS.has_feature("editor"):
		return "user://" + FILE_NAME
	return OS.get_executable_path().get_base_dir().path_join(FILE_NAME)


func loadAll() -> void:
	var config: ConfigFile = ConfigFile.new()
	var loadError: Error = config.load(getConfigPath())
	if loadError == ERR_FILE_NOT_FOUND:
		return
	if loadError != OK:
		push_error("Could not load settings from %s (error %d)" % [getConfigPath(), loadError])
		return

	loadConfig(config)
	settingsLoaded.emit()


func loadConfig(config: ConfigFile) -> void:
	var savedVersion: int = int(config.get_value(SECTION_META, "inputSchemeVersion", 0))
	if savedVersion == INPUT_SCHEME_VERSION:
		loadInput(config)
	loadDisplay(config)
	loadAudio(config)


func saveAll() -> Error:
	var config: ConfigFile = ConfigFile.new()
	saveInput(config)
	config.set_value(SECTION_DISPLAY, "fullscreen", fullscreen)
	for busName: String in CONFIGURABLE_BUSES:
		config.set_value(SECTION_AUDIO, busName, float(busVolumes[busName]))

	var saveError: Error = config.save(getConfigPath())
	if saveError != OK:
		push_error("Could not save settings to %s (error %d)" % [getConfigPath(), saveError])
		return saveError

	settingsSaved.emit()
	return OK


func captureDefaults() -> void:
	defaultInput.clear()
	inputActions.clear()
	for action: StringName in InputMap.get_actions():
		var actionName: String = str(action)
		if not actionName.begins_with("p1_") and not actionName.begins_with("p2_"):
			continue
		inputActions.append(action)
		defaultInput[action] = serializeAction(InputMap.action_get_events(action))


func resetAction(action: StringName) -> Error:
	if not defaultInput.has(action):
		push_warning("No default input binding recorded for '%s'" % action)
		return ERR_DOES_NOT_EXIST

	var events: Array[InputEvent] = deserializeAction(defaultInput[action])
	applyInputEvents(action, events)
	return saveAll()


func resetAllInput() -> Error:
	for action: StringName in inputActions:
		if defaultInput.has(action):
			var events: Array[InputEvent] = deserializeAction(defaultInput[action])
			applyInputEvents(action, events)
	return saveAll()


func setActionEvents(action: StringName, events: Array[InputEvent]) -> Error:
	if not inputActions.has(action):
		push_warning("Cannot bind keys for unknown action '%s'" % action)
		return ERR_DOES_NOT_EXIST
	if events.is_empty():
		push_warning("Cannot clear all input events for action '%s'" % action)
		return ERR_INVALID_PARAMETER
	for event: InputEvent in events:
		if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
			push_warning("Unsupported input event type for '%s'" % action)
			return ERR_INVALID_PARAMETER

	applyInputEvents(action, events)
	return saveAll()


func setFullscreen(isFullscreen: bool) -> Error:
	fullscreen = isFullscreen
	applyDisplay()
	return saveAll()


func setBusVolume(busName: String, linearVolume: float) -> Error:
	if not CONFIGURABLE_BUSES.has(busName):
		push_warning("Unknown configurable audio bus '%s'" % busName)
		return ERR_DOES_NOT_EXIST
	if AudioServer.get_bus_index(busName) < 0:
		push_warning("Audio bus '%s' is not configured" % busName)
		return ERR_DOES_NOT_EXIST

	busVolumes[busName] = clampf(linearVolume, 0.0, 1.0)
	applyBusVolume(busName)
	return saveAll()


func loadInput(config: ConfigFile) -> void:
	if not config.has_section(SECTION_INPUT):
		return

	for actionKey: String in config.get_section_keys(SECTION_INPUT):
		var action: StringName = StringName(actionKey)
		if not inputActions.has(action):
			push_warning("Ignoring saved binding for unknown action '%s'" % actionKey)
			continue

		var eventData: Variant = config.get_value(SECTION_INPUT, actionKey)
		var events: Array[InputEvent] = deserializeAction(eventData)
		if events.is_empty():
			push_warning("Ignoring invalid or empty saved binding for '%s'" % actionKey)
			continue
		applyInputEvents(action, events)


func saveInput(config: ConfigFile) -> void:
	for action: StringName in inputActions:
		var eventData: Array[Dictionary] = serializeAction(InputMap.action_get_events(action))
		config.set_value(SECTION_INPUT, str(action), eventData)
	config.set_value(SECTION_META, "inputSchemeVersion", INPUT_SCHEME_VERSION)


func loadDisplay(config: ConfigFile) -> void:
	if config.has_section_key(SECTION_DISPLAY, "fullscreen"):
		fullscreen = bool(config.get_value(SECTION_DISPLAY, "fullscreen"))
		applyDisplay()


func applyDisplay() -> void:
	var mode: DisplayServer.WindowMode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN
		if fullscreen
		else DisplayServer.WINDOW_MODE_WINDOWED
	)
	DisplayServer.window_set_mode(mode)


func loadAudio(config: ConfigFile) -> void:
	for busName: String in CONFIGURABLE_BUSES:
		if config.has_section_key(SECTION_AUDIO, busName):
			busVolumes[busName] = clampf(
				float(config.get_value(SECTION_AUDIO, busName)),
				0.0,
				1.0
			)
		applyBusVolume(busName)


func applyBusVolume(busName: String) -> void:
	var busIndex: int = AudioServer.get_bus_index(busName)
	if busIndex < 0:
		push_warning("Audio bus '%s' is not configured" % busName)
		return

	var volume: float = float(busVolumes[busName])
	var volumeDb: float = linear_to_db(maxf(volume, 0.0001))
	AudioServer.set_bus_volume_db(busIndex, volumeDb)


func serializeAction(events: Array[InputEvent]) -> Array[Dictionary]:
	var eventData: Array[Dictionary] = []
	for event: InputEvent in events:
		if event is InputEventKey:
			var keyEvent: InputEventKey = event as InputEventKey
			eventData.append({
				"type": "key",
				"keycode": keyEvent.keycode,
				"physicalKeycode": keyEvent.physical_keycode,
				"keyLabel": keyEvent.key_label,
				"unicode": keyEvent.unicode,
				"location": keyEvent.location,
				"alt": keyEvent.alt_pressed,
				"shift": keyEvent.shift_pressed,
				"ctrl": keyEvent.ctrl_pressed,
				"meta": keyEvent.meta_pressed,
			})
		elif event is InputEventJoypadButton:
			var padEvent: InputEventJoypadButton = event as InputEventJoypadButton
			eventData.append({
				"type": "joypad_button",
				"device": padEvent.device,
				"buttonIndex": padEvent.button_index,
			})
		elif event is InputEventJoypadMotion:
			var motionEvent: InputEventJoypadMotion = event as InputEventJoypadMotion
			eventData.append({
				"type": "joypad_motion",
				"device": motionEvent.device,
				"axis": motionEvent.axis,
				"axisValue": motionEvent.axis_value,
			})
	return eventData


func deserializeAction(value: Variant) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	if not value is Array:
		return events

	for eventData: Variant in value:
		if not eventData is Dictionary:
			return []
		var event: InputEvent = deserializeEvent(eventData)
		if event == null:
			return []
		events.append(event)
	return events


func deserializeKeyEvent(eventData: Dictionary) -> InputEventKey:
	if str(eventData.get("type", "")) != "key":
		return null

	var keyEvent: InputEventKey = InputEventKey.new()
	keyEvent.keycode = int(eventData.get("keycode", 0))
	keyEvent.physical_keycode = int(eventData.get("physicalKeycode", 0))
	keyEvent.key_label = int(eventData.get("keyLabel", 0))
	keyEvent.unicode = int(eventData.get("unicode", 0))
	keyEvent.location = int(eventData.get("location", 0))
	keyEvent.alt_pressed = bool(eventData.get("alt", false))
	keyEvent.shift_pressed = bool(eventData.get("shift", false))
	keyEvent.ctrl_pressed = bool(eventData.get("ctrl", false))
	keyEvent.meta_pressed = bool(eventData.get("meta", false))
	return keyEvent


func deserializeEvent(eventData: Dictionary) -> InputEvent:
	match str(eventData.get("type", "")):
		"key":
			return deserializeKeyEvent(eventData)
		"joypad_button":
			var padEvent: InputEventJoypadButton = InputEventJoypadButton.new()
			padEvent.device = int(eventData.get("device", -1))
			padEvent.button_index = int(eventData.get("buttonIndex", 0))
			return padEvent
		"joypad_motion":
			var motionEvent: InputEventJoypadMotion = InputEventJoypadMotion.new()
			motionEvent.device = int(eventData.get("device", -1))
			motionEvent.axis = int(eventData.get("axis", 0))
			motionEvent.axis_value = float(eventData.get("axisValue", 0.0))
			return motionEvent
	return null


func applyInputEvents(action: StringName, events: Array[InputEvent]) -> void:
	InputMap.action_erase_events(action)
	for event: InputEvent in events:
		InputMap.action_add_event(action, event)
