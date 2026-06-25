class_name PlayerCultivationState
extends RefCounted

enum Realm {
	MORTAL,
	QI_CONDENSATION,
	FOUNDATION,
	GOLDEN_CORE,
	NASCENT_SOUL,
}

enum RoleRoute {
	GATE_DISCIPLE,
	FOX_DEMON,
	WANDERING_MEDIC,
}

const QI_CONDENSATION_THRESHOLD: float = 100.0
const FOUNDATION_THRESHOLD: float = 260.0
const GOLDEN_CORE_THRESHOLD: float = 520.0
const NASCENT_SOUL_THRESHOLD: float = 900.0

var _realm: Realm = Realm.MORTAL
var _role_route: RoleRoute = RoleRoute.GATE_DISCIPLE
var _total_progress: float = 0.0

## Sets the current role route that shapes cultivation speed and future builds.
func set_role_route(route: RoleRoute) -> void:
	_role_route = route

## Returns the selected role route.
func get_role_route() -> RoleRoute:
	return _role_route

## Sets the realm directly for loading, tests, or debug setup.
func set_realm(realm: Realm) -> void:
	_realm = realm
	_total_progress = maxf(_total_progress, _get_threshold_for_realm(realm))

## Returns the current cultivation realm.
func get_realm() -> Realm:
	return _realm

## Practices cultivation for a duration scaled by Dao Heart stability.
func practice(seconds: float, dao_heart_value: float) -> void:
	if seconds <= 0.0 or is_nan(seconds) or is_inf(seconds):
		return
	if is_nan(dao_heart_value) or is_inf(dao_heart_value):
		return

	var dao_factor := clampf(dao_heart_value / 100.0, 0.15, 1.25)
	_total_progress += seconds * _get_route_rate() * dao_factor
	_update_realm_from_progress()

## Returns total accumulated cultivation progress.
func get_total_progress() -> float:
	return _total_progress

## Returns true after reaching Golden Core.
func has_unlocked_bigu_pill() -> bool:
	return _realm >= Realm.GOLDEN_CORE

## Returns cultivation state for HUDs, saves, and tests.
func get_snapshot() -> Dictionary[String, Variant]:
	return {
		"realm": _realm,
		"realm_name": get_realm_display_name(_realm),
		"role_route": _role_route,
		"role_name": get_role_route_display_name(_role_route),
		"total_progress": _total_progress,
		"bigu_pill_unlocked": has_unlocked_bigu_pill(),
	}

## Returns a player-facing realm name.
static func get_realm_display_name(realm: Realm) -> String:
	match realm:
		Realm.MORTAL:
			return "凡人"
		Realm.QI_CONDENSATION:
			return "炼气"
		Realm.FOUNDATION:
			return "筑基"
		Realm.GOLDEN_CORE:
			return "金丹"
		Realm.NASCENT_SOUL:
			return "元婴"
		_:
			return "未知"

## Returns a player-facing route name.
static func get_role_route_display_name(route: RoleRoute) -> String:
	match route:
		RoleRoute.GATE_DISCIPLE:
			return "守门弟子"
		RoleRoute.FOX_DEMON:
			return "狐妖"
		RoleRoute.WANDERING_MEDIC:
			return "游方医修"
		_:
			return "未知"

func _get_route_rate() -> float:
	match _role_route:
		RoleRoute.GATE_DISCIPLE:
			return 1.0
		RoleRoute.FOX_DEMON:
			return 1.18
		RoleRoute.WANDERING_MEDIC:
			return 0.92
		_:
			return 1.0

func _update_realm_from_progress() -> void:
	if _total_progress >= NASCENT_SOUL_THRESHOLD:
		_realm = Realm.NASCENT_SOUL
	elif _total_progress >= GOLDEN_CORE_THRESHOLD:
		_realm = Realm.GOLDEN_CORE
	elif _total_progress >= FOUNDATION_THRESHOLD:
		_realm = Realm.FOUNDATION
	elif _total_progress >= QI_CONDENSATION_THRESHOLD:
		_realm = Realm.QI_CONDENSATION
	else:
		_realm = Realm.MORTAL

func _get_threshold_for_realm(realm: Realm) -> float:
	match realm:
		Realm.QI_CONDENSATION:
			return QI_CONDENSATION_THRESHOLD
		Realm.FOUNDATION:
			return FOUNDATION_THRESHOLD
		Realm.GOLDEN_CORE:
			return GOLDEN_CORE_THRESHOLD
		Realm.NASCENT_SOUL:
			return NASCENT_SOUL_THRESHOLD
		_:
			return 0.0
