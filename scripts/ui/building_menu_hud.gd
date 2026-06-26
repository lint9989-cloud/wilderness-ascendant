class_name BuildingMenuHud
extends CanvasLayer

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")

@export var construction_controller_path: NodePath
@export var cultivation_controller_path: NodePath

var _label: Label
var _construction_controller: Node
var _cultivation_controller: CultivationController
var _building_definitions: Array[RefCounted] = []
var _refresh_elapsed: float = 0.0

func _ready() -> void:
	_construction_controller = get_node_or_null(construction_controller_path)
	_cultivation_controller = get_node_or_null(cultivation_controller_path) as CultivationController
	_building_definitions.assign(BuildingCatalogScript.get_all_buildings())
	_label = Label.new()
	_label.position = Vector2(700.0, 300.0)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 13)
	add_child(_label)
	_refresh()

func _process(delta: float) -> void:
	_refresh_elapsed += delta
	if _refresh_elapsed < 0.25:
		return

	_refresh_elapsed = 0.0
	_refresh()

func _refresh() -> void:
	if _label == null:
		return

	var realm := _get_realm()
	var lines: Array[String] = ["建造：6 火堆 / 7 草席；境界解锁预览"]

	for building in _building_definitions:
		var unlock_realm := int(building.get("unlock_realm"))
		var state := "可建造" if realm >= unlock_realm else "未解锁"
		lines.append(
			"%s  %s  %s"
			% [String(building.get("display_name")), String(building.get("category")), state]
		)

	var last_error := _get_last_construction_error()
	if not last_error.is_empty():
		lines.append("提示：%s" % last_error)

	_label.text = "\n".join(lines)

func _get_realm() -> PlayerCultivationState.Realm:
	if _cultivation_controller == null:
		return PlayerCultivationState.Realm.MORTAL

	return _cultivation_controller.get_cultivation_state().get_realm()

func _get_last_construction_error() -> String:
	if _construction_controller == null or not _construction_controller.has_method("get_last_error"):
		return ""

	return String(_construction_controller.call("get_last_error"))
