class_name WorldCellData
extends RefCounted

var biome_id: int = BiomeType.Id.MORTAL_VALLEY
var terrain_noise_value: float = 0.0
var height_value: float = 0.0
var moisture_value: float = 0.0
var spirit_value: float = 0.0
var yin_value: float = 0.0

var is_walkable: bool = true
var has_road: bool = false
var has_water: bool = false
var has_structure: bool = false
var resource_id: String = ""
var point_of_interest_id: String = ""

## Creates a value copy so later systems can snapshot generated cells safely.
func duplicate_cell() -> WorldCellData:
	var copy := WorldCellData.new()
	copy.biome_id = biome_id
	copy.terrain_noise_value = terrain_noise_value
	copy.height_value = height_value
	copy.moisture_value = moisture_value
	copy.spirit_value = spirit_value
	copy.yin_value = yin_value
	copy.is_walkable = is_walkable
	copy.has_road = has_road
	copy.has_water = has_water
	copy.has_structure = has_structure
	copy.resource_id = resource_id
	copy.point_of_interest_id = point_of_interest_id
	return copy
