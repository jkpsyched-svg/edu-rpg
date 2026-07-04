extends Node

const REGIONS := {
	"sunlit_harbor": "res://scenes/regions/SunlitHarbor.tscn",
	"sky_garden": "res://scenes/regions/SkyGarden.tscn",
	"memory_museum": "res://scenes/regions/MemoryMuseum.tscn",
}

func scene_for(region_id: String) -> String:
	return REGIONS.get(region_id, REGIONS["sunlit_harbor"])

func all_region_ids() -> PackedStringArray:
	return PackedStringArray(REGIONS.keys())

func display_name(region_id: String, locale: String) -> String:
	match region_id:
		"sunlit_harbor":
			return "햇살 항구" if locale == "ko" else "Sunlit Harbor"
		"sky_garden":
			return "하늘 정원" if locale == "ko" else "Sky Garden"
		"memory_museum":
			return "기억 박물관" if locale == "ko" else "Memory Museum"
		_:
			return region_id