class_name BiomePressureRules
extends RefCounted

## Creates the reusable pressure profile for one of the five core biomes.
static func create_profile(biome_id: int) -> BiomePressureProfile:
	match biome_id:
		BiomeType.Id.SPIRIT_BAMBOO_FOREST:
			return BiomePressureProfile.new(biome_id, 1, 0.01, 0.03, 0.0, 0.0, 0.08)
		BiomeType.Id.CORRUPTED_WOOD_FOREST:
			return BiomePressureProfile.new(biome_id, 2, 0.05, 0.08, 0.008, 0.007, 0.02)
		BiomeType.Id.YIN_MIST_SWAMP:
			return BiomePressureProfile.new(biome_id, 3, 0.12, 0.12, 0.006, 0.006, 0.04)
		BiomeType.Id.SWORD_GRAVE_WASTELAND:
			return BiomePressureProfile.new(biome_id, 4, 0.10, 0.10, 0.025, 0.015, 0.06)
		_:
			return BiomePressureProfile.new(BiomeType.Id.MORTAL_VALLEY, 0, 0.0, 0.04, 0.0, 0.0, 0.01)
