## Per-device preferences and the Sanctuary return checkpoint, saved to user://settings.cfg (IndexedDB on the web).
class_name Settings
extends RefCounted

const PATH := "user://settings.cfg"


static var path := PATH


static func get_value(section: String, key: String, default = null):
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		return default
	return cf.get_value(section, key, default)


static func set_value(section: String, key: String, value) -> void:
	var cf := ConfigFile.new()
	cf.load(path)
	cf.set_value(section, key, value)
	cf.save(path)
