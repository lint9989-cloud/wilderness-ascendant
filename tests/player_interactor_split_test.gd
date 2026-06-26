extends SceneTree

const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const GatheringInteractorScript := preload("res://scripts/player/player_gathering_interactor.gd")
const BuildingInteractorScript := preload("res://scripts/player/player_building_interactor.gd")
const InputControllerScript := preload("res://scripts/player/player_input_controller.gd")
const GAME_MAP := preload("res://scenes/map/game_map.tscn")

func _init() -> void:
	var passed := _validate_game_player_uses_interactors()
	passed = _validate_game_player_line_count() and passed
	if passed:
		print("Player interactor split test passed.")
		quit(0)
	else:
		quit(1)

func _validate_game_player_uses_interactors() -> bool:
	var game_map := GAME_MAP.instantiate()
	var player := game_map.get_node_or_null("GamePlayer") as GamePlayer
	var gathering := player.get_node_or_null("PlayerGatheringInteractor")
	var building := player.get_node_or_null("PlayerBuildingInteractor")
	var input_controller := player.get_node_or_null("PlayerInputController")
	var passed := (
		_expect_true("game player exists", player != null)
		and _expect_true("gathering interactor child exists", gathering != null and gathering.get_script() == GatheringInteractorScript)
		and _expect_true("building interactor child exists", building != null and building.get_script() == BuildingInteractorScript)
		and _expect_true("input controller child exists", input_controller != null and input_controller.get_script() == InputControllerScript)
		and _expect_true("public gather method remains callable", player.has_method("gather_nearest_resource"))
		and _expect_true("public build method remains callable", player.has_method("build_catalog_building"))
		and _expect_true("public campfire method remains callable", player.has_method("place_campfire"))
	)
	game_map.free()
	return passed

func _validate_game_player_line_count() -> bool:
	var text := FileAccess.get_file_as_string("res://scripts/player/game_player.gd")
	return _expect_true("GamePlayer stays under 400 lines", text.split("\n").size() <= 400)

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
