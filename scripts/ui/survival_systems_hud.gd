class_name SurvivalSystemsHud
extends CanvasLayer

@export var ghost_threat_path: NodePath
@export var human_director_path: NodePath
@export var settlement_path: NodePath
@export var cultivation_path: NodePath

var _ghost_threat: GhostNightThreatController
var _human_director: HumanEncounterDirector
var _settlement: SettlementController
var _cultivation: CultivationController
var _label: Label

func _ready() -> void:
	_ghost_threat = get_node_or_null(ghost_threat_path) as GhostNightThreatController
	_human_director = get_node_or_null(human_director_path) as HumanEncounterDirector
	_settlement = get_node_or_null(settlement_path) as SettlementController
	_cultivation = get_node_or_null(cultivation_path) as CultivationController
	_build_hud()
	_refresh_text()

func _process(_delta: float) -> void:
	_refresh_text()

func _build_hud() -> void:
	var panel := PanelContainer.new()
	panel.offset_left = 18.0
	panel.offset_top = 190.0
	panel.custom_minimum_size = Vector2(360.0, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.045, 0.74)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 12)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	margin.add_child(_label)

func _refresh_text() -> void:
	if _label == null:
		return

	var ghost_text := "夜鬼: -"
	if _ghost_threat != null:
		var ghost_snapshot := _ghost_threat.get_status_snapshot()
		ghost_text = "夜鬼: 侵扰" if bool(ghost_snapshot["ghosts_active"]) else "夜鬼: 安全"

	var human_text := "人类: -"
	if _human_director != null:
		var human_snapshot := _human_director.get_status_snapshot()
		human_text = "人类: %s  失控炼化:%s" % [
			int(human_snapshot["available_humans"]),
			int(human_snapshot["forced_refinements"]),
		]

	var settlement_text := "队友/建造: -"
	if _settlement != null:
		var settlement_snapshot := _settlement.get_status_snapshot()
		settlement_text = "队友:%s  建造队列:%s  完成:%s" % [
			int(settlement_snapshot["companions"]),
			int(settlement_snapshot["pending_orders"]),
			int(settlement_snapshot["completed_orders"]),
		]

	var cultivation_text := "修炼: -"
	if _cultivation != null:
		var cultivation_snapshot := _cultivation.get_status_snapshot()
		cultivation_text = "修炼:%s/%s/%s  辟谷:%s" % [
			str(cultivation_snapshot["role_name"]),
			str(cultivation_snapshot["technique_name"]),
			str(cultivation_snapshot["realm_name"]),
			"已解锁" if bool(cultivation_snapshot["bigu_pill_unlocked"]) else "未解锁",
		]

	_label.text = "%s\n%s\n%s\n%s\nQ招募  V炼化  B建造火堆  T修炼" % [
		ghost_text,
		human_text,
		settlement_text,
		cultivation_text,
	]
