extends SceneTree

const GhostNightThreatControllerScript := preload("res://scripts/gameplay/ghost_night_threat_controller.gd")
const DaoHeartIllusionOverlayScript := preload("res://scripts/ui/dao_heart_illusion_overlay.gd")
const HumanEncounterDirectorScript := preload("res://scripts/gameplay/human_encounter_director.gd")
const HumanEncounterActorScript := preload("res://scripts/gameplay/human_encounter_actor.gd")
const SettlementControllerScript := preload("res://scripts/gameplay/settlement_controller.gd")
const CompanionWorkerScript := preload("res://scripts/gameplay/companion_worker.gd")
const CultivationControllerScript := preload("res://scripts/gameplay/cultivation_controller.gd")
const PlayerCultivationStateScript := preload("res://scripts/player/player_cultivation_state.gd")
const WorldPoiRoadLayerScript := preload("res://scripts/map/world_poi_road_layer.gd")
const WorldTimeSystemScript := preload("res://scripts/world/world_time_system.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const WorldGeneratorScript := preload("res://scripts/world/world_generator.gd")
const WorldGroundTileLayerScript := preload("res://scripts/map/world_ground_tile_layer.gd")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")
const GAME_MAP := preload("res://scenes/map/game_map.tscn")

func _init() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	if not _validate_ghost_threat_and_hallucination():
		quit(1)
		return
	if not _validate_human_encounters_and_forced_refinement():
		quit(1)
		return
	if not _validate_settlement_queue_and_companion_work():
		quit(1)
		return
	if not _validate_cultivation_routes():
		quit(1)
		return
	if not _validate_poi_road_layer_and_scene_integration():
		quit(1)
		return

	print("Full survival slice test passed.")
	quit(0)

func _validate_ghost_threat_and_hallucination() -> bool:
	var host := Node.new()
	var generator: WorldGenerator = WorldGeneratorScript.new()
	generator.name = "WorldGenerator"
	generator.auto_generate_on_ready = false
	host.add_child(generator)
	var player: GamePlayer = GamePlayerScript.new()
	player.name = "Player"
	player.world_generator_path = NodePath("../WorldGenerator")
	host.add_child(player)
	var time_system: WorldTimeSystem = WorldTimeSystemScript.new()
	time_system.name = "Time"
	time_system.auto_advance = false
	time_system.start_time_of_day = 0.80
	time_system.reset_clock()
	host.add_child(time_system)
	var building_layer: WorldBuildingLayerScript = WorldBuildingLayerScript.new()
	building_layer.name = "BuildingLayer"
	building_layer.campfire_scene = CAMPFIRE_SCENE
	host.add_child(building_layer)
	var threat: GhostNightThreatController = GhostNightThreatControllerScript.new()
	threat.name = "GhostThreat"
	threat.player_path = NodePath("../Player")
	threat.time_system_path = NodePath("../Time")
	threat.building_layer_path = NodePath("../BuildingLayer")
	host.add_child(threat)
	root.add_child(host)

	var stats := player.get_survival_stats()
	stats.dao_heart = 5.0
	stats.health = 90.0
	threat._ready()
	threat.advance_threat(4.0)
	var unprotected_snapshot := threat.get_status_snapshot()
	var unprotected_passed := (
		_expect_true("unprotected night ghost threat is active", bool(unprotected_snapshot["ghosts_active"]))
		and _expect_true("ghost pressure lowers dao heart", stats.dao_heart < 5.0)
		and _expect_true("ghost attack lowers health", stats.health < 90.0)
		and _expect_true("ghost visuals are requested", int(unprotected_snapshot["visible_ghosts"]) > 0)
	)
	if not unprotected_passed:
		host.free()
		return false

	stats.reset_to_defaults()
	stats.dao_heart = 5.0
	stats.health = 90.0
	building_layer.place_campfire(player.global_position)
	threat.advance_threat(4.0)
	var protected_snapshot := threat.get_status_snapshot()
	var protected_passed := (
		_expect_true("campfire protection disables ghost pressure", not bool(protected_snapshot["ghosts_active"]))
		and _expect_close("protected dao heart is preserved", stats.dao_heart, 5.0)
		and _expect_close("protected health is preserved", stats.health, 90.0)
	)
	if not protected_passed:
		host.free()
		return false

	var overlay: DaoHeartIllusionOverlay = DaoHeartIllusionOverlayScript.new()
	overlay.player_path = NodePath("../Player")
	host.add_child(overlay)
	overlay._ready()
	stats.dao_heart = 1.0
	overlay.refresh_overlay_state()
	var hidden_passed := _expect_true("illusion overlay hides above zero dao heart", not overlay.is_hallucinating())
	stats.dao_heart = 0.0
	overlay.refresh_overlay_state()
	var visible_passed := _expect_true("illusion overlay appears at zero dao heart", overlay.is_hallucinating())
	host.free()
	return hidden_passed and visible_passed

func _validate_human_encounters_and_forced_refinement() -> bool:
	var host := Node.new()
	var generator: WorldGenerator = WorldGeneratorScript.new()
	generator.name = "WorldGenerator"
	generator.auto_generate_on_ready = false
	host.add_child(generator)
	var player: GamePlayer = GamePlayerScript.new()
	player.name = "Player"
	player.world_generator_path = NodePath("../WorldGenerator")
	host.add_child(player)
	var settlement: SettlementController = SettlementControllerScript.new()
	settlement.name = "Settlement"
	settlement.player_path = NodePath("../Player")
	host.add_child(settlement)
	var director: HumanEncounterDirector = HumanEncounterDirectorScript.new()
	director.name = "HumanDirector"
	director.player_path = NodePath("../Player")
	director.settlement_path = NodePath("../Settlement")
	director.encounter_seed = 42
	host.add_child(director)
	root.add_child(host)
	director._ready()
	settlement._ready()

	var first_actor: HumanEncounterActor = director.spawn_encounter_at(Vector2(32.0, 0.0))
	if not (
		_expect_true("human encounter spawns an actor", first_actor != null)
		and _expect_true("spawned human is available", first_actor.is_available())
	):
		host.free()
		return false

	var recruited := director.recruit_nearest_human()
	if not (
		_expect_true("nearest human can be recruited", recruited)
		and _expect_true("recruitment adds a companion", settlement.get_companion_count() == 1)
		and _expect_true("recruited encounter is consumed", director.get_available_human_count() == 0)
	):
		host.free()
		return false

	var second_actor: HumanEncounterActor = director.spawn_encounter_at(Vector2(24.0, 0.0))
	var dao_before := player.get_survival_stats().dao_heart
	var refined := director.refine_nearest_human()
	if not (
		_expect_true("nearest human can be refined", second_actor != null and refined)
		and _expect_true("refinement increases demon intent", player.get_demon_state().demon_intent > 0.0)
		and _expect_true("refinement lowers dao heart", player.get_survival_stats().dao_heart < dao_before)
		and _expect_true("refined encounter is consumed", director.get_available_human_count() == 0)
	):
		host.free()
		return false

	player.get_demon_state().add_demon_intent(100.0)
	player.get_survival_stats().dao_heart = 40.0
	var companion_count_before := settlement.get_companion_count()
	director.advance_director(1.0)
	var forced_passed := (
		_expect_true("uncontrolled demon auto-refines a nearby companion", settlement.get_companion_count() < companion_count_before)
		and _expect_true("forced refinement is counted", int(director.get_status_snapshot()["forced_refinements"]) >= 1)
	)
	host.free()
	return forced_passed

func _validate_settlement_queue_and_companion_work() -> bool:
	var host := Node.new()
	var generator: WorldGenerator = WorldGeneratorScript.new()
	generator.name = "WorldGenerator"
	generator.auto_generate_on_ready = false
	host.add_child(generator)
	var player: GamePlayer = GamePlayerScript.new()
	player.name = "Player"
	player.world_generator_path = NodePath("../WorldGenerator")
	host.add_child(player)
	var building_layer: WorldBuildingLayerScript = WorldBuildingLayerScript.new()
	building_layer.name = "BuildingLayer"
	building_layer.campfire_scene = CAMPFIRE_SCENE
	host.add_child(building_layer)
	var settlement: SettlementController = SettlementControllerScript.new()
	settlement.name = "Settlement"
	settlement.player_path = NodePath("../Player")
	settlement.building_layer_path = NodePath("../BuildingLayer")
	host.add_child(settlement)
	root.add_child(host)
	settlement._ready()

	var companion: CompanionWorker = settlement.add_companion("helper_01", Vector2.ZERO)
	var enqueued := settlement.enqueue_work_order(SettlementWorkOrder.BUILD_CAMPFIRE, Vector2(64.0, 0.0))
	settlement.advance_settlement(10.0)
	var passed := (
		_expect_true("companion is created", companion != null)
		and _expect_true("campfire work order enqueues", enqueued)
		and _expect_true("companion work completes queue", settlement.get_completed_order_count() == 1)
		and _expect_true("completed campfire order places a campfire", building_layer.count_campfires() == 1)
	)
	host.free()
	return passed

func _validate_cultivation_routes() -> bool:
	var state: PlayerCultivationState = PlayerCultivationStateScript.new()
	state.set_role_route(PlayerCultivationState.RoleRoute.FOX_DEMON)
	state.set_active_technique(PlayerCultivationState.Technique.MOON_CHARM_ART)
	state.practice(500.0, 100.0)
	state.practice(500.0, 100.0)
	var progressed := (
		_expect_true("cultivation gains progress", state.get_total_progress() > 0.0)
		and _expect_true("fox route is retained", state.get_role_route() == PlayerCultivationState.RoleRoute.FOX_DEMON)
		and _expect_true("active technique is retained", state.get_active_technique() == PlayerCultivationState.Technique.MOON_CHARM_ART)
		and _expect_true("cultivation snapshot names technique", str(state.get_snapshot()["technique_name"]) == "月影魅术")
	)
	state.set_realm(PlayerCultivationState.Realm.GOLDEN_CORE)
	var bigu_passed := _expect_true("golden core unlocks bigu pill", state.has_unlocked_bigu_pill())

	var host := Node.new()
	var generator: WorldGenerator = WorldGeneratorScript.new()
	generator.name = "WorldGenerator"
	generator.auto_generate_on_ready = false
	host.add_child(generator)
	var player: GamePlayer = GamePlayerScript.new()
	player.name = "Player"
	player.world_generator_path = NodePath("../WorldGenerator")
	host.add_child(player)
	var controller: CultivationController = CultivationControllerScript.new()
	controller.name = "Cultivation"
	controller.player_path = NodePath("../Player")
	host.add_child(controller)
	root.add_child(host)
	controller._ready()
	controller.practice_for(20.0)
	var controller_passed := _expect_true("cultivation controller advances state", controller.get_cultivation_state().get_total_progress() > 0.0)
	host.free()
	return progressed and bigu_passed and controller_passed

func _validate_poi_road_layer_and_scene_integration() -> bool:
	var generator: WorldGenerator = WorldGeneratorScript.new()
	generator.auto_generate_on_ready = false
	var map_data := generator.generate_world(1001)
	var scene_generator: WorldGenerator = WorldGeneratorScript.new()
	scene_generator.name = "WorldGenerator"
	scene_generator.auto_generate_on_ready = false
	var ground_layer: WorldGroundTileLayer = WorldGroundTileLayerScript.new()
	ground_layer.world_generator_path = NodePath("../WorldGenerator")
	ground_layer.render_cell_size = 4.0
	var layer: WorldPoiRoadLayer = WorldPoiRoadLayerScript.new()
	layer.ground_layer_path = NodePath("../Ground")
	var host := Node.new()
	host.add_child(scene_generator)
	ground_layer.name = "Ground"
	host.add_child(ground_layer)
	host.add_child(layer)
	root.add_child(host)
	layer._ready()
	layer.set_map_data(map_data)
	var layer_passed := (
		_expect_true("poi road layer reads generated POIs", layer.get_rendered_poi_count() == map_data.points_of_interest.size())
		and _expect_true("poi road layer reads generated roads", layer.get_rendered_road_cell_count() == map_data.count_road_cells())
	)
	var game_map := GAME_MAP.instantiate()
	var scene_building_layer := game_map.get_node_or_null("BuildingLayer") as WorldBuildingLayerScript
	var scene_construction_controller := game_map.get_node_or_null("BuildingConstructionController")
	var scene_building_menu := game_map.get_node_or_null("BuildingMenuHud")
	var scene_production_controller := game_map.get_node_or_null("ProductionController")
	var scene_production_menu := game_map.get_node_or_null("ProductionMenuHud")
	var scene_player := game_map.get_node_or_null("GamePlayer")
	var scene_settlement := game_map.get_node_or_null("SettlementController")
	var scene_passed := (
		_expect_true("game map has ghost threat controller", game_map.get_node_or_null("GhostNightThreat") != null)
		and _expect_true("game map has human encounter director", game_map.get_node_or_null("HumanEncounterDirector") != null)
		and _expect_true("game map has settlement controller", game_map.get_node_or_null("SettlementController") != null)
		and _expect_true("game map has cultivation controller", game_map.get_node_or_null("CultivationController") != null)
		and _expect_true("game map has POI road layer", game_map.get_node_or_null("PoiRoadLayer") != null)
		and _expect_true("game map has building construction controller", scene_construction_controller != null)
		and _expect_true("game map has building menu HUD", scene_building_menu != null)
		and _expect_true("game map has production controller", scene_production_controller != null)
		and _expect_true("game map has production menu HUD", scene_production_menu != null)
		and _expect_true("game map building layer has generic building scene", scene_building_layer != null and scene_building_layer.generic_building_scene != null)
		and _expect_true("construction controller targets player", scene_construction_controller != null and scene_construction_controller.get("player_path") == NodePath("../GamePlayer"))
		and _expect_true("construction controller targets building layer", scene_construction_controller != null and scene_construction_controller.get("building_layer_path") == NodePath("../BuildingLayer"))
		and _expect_true("production controller targets player", scene_production_controller != null and scene_production_controller.get("player_path") == NodePath("../GamePlayer"))
		and _expect_true("production controller targets building layer", scene_production_controller != null and scene_production_controller.get("building_layer_path") == NodePath("../BuildingLayer"))
		and _expect_true("production menu targets controller", scene_production_menu != null and scene_production_menu.get("production_controller_path") == NodePath("../ProductionController"))
		and _expect_true("game player targets construction controller", scene_player != null and scene_player.get("construction_controller_path") == NodePath("../BuildingConstructionController"))
		and _expect_true("settlement targets world generator", scene_settlement != null and scene_settlement.get("world_generator_path") == NodePath("../WorldGenerator"))
		and _expect_true("settlement targets ground layer", scene_settlement != null and scene_settlement.get("ground_layer_path") == NodePath("../gasslandmaplayer"))
		and _expect_true("building menu targets construction controller", scene_building_menu != null and scene_building_menu.get("construction_controller_path") == NodePath("../BuildingConstructionController"))
		and _expect_true("building menu targets cultivation controller", scene_building_menu != null and scene_building_menu.get("cultivation_controller_path") == NodePath("../CultivationController"))
		and _expect_true("game map has survival systems HUD", game_map.get_node_or_null("SurvivalSystemsHud") != null)
		and _expect_true("game map has hallucination overlay", game_map.get_node_or_null("DaoHeartIllusionOverlay") != null)
	)
	game_map.free()
	host.free()
	generator.free()
	return layer_passed and scene_passed

func _expect_true(label: String, condition: bool) -> bool:
	if condition:
		return true
	printerr("Failed: %s" % label)
	return false

func _expect_close(label: String, actual: float, expected: float) -> bool:
	if absf(actual - expected) <= 0.0001:
		return true
	printerr("Failed: %s actual=%s expected=%s" % [label, actual, expected])
	return false
