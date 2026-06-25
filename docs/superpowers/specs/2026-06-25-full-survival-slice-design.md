# Full Survival Slice Design

## Goal

Build a playable first-pass vertical slice for the missing survival systems: night ghosts, Dao Heart collapse hallucinations, human encounters with recruit/refine choices, forced evil-cultivator refinement, a simple settlement queue with AI companions, cultivation routes, and visible special locations/roads.

## Approach

This is a pragmatic first version, not final production depth. All missing art is procedural drawing. Existing world data stays authoritative: generators output pure map data, while render/gameplay layers read that data. New gameplay systems are focused nodes with small APIs and direct tests.

## Player-facing loop

At night, being outside campfire protection triggers ghost pressure and visible ghost shapes. Dao Heart reaching zero enables a hallucination overlay. Human wanderers can appear near the player; the player can recruit them as helpers or refine them, increasing hidden demon intent. If demon intent becomes uncontrolled and Dao Heart is low, nearby humans or companions are refined automatically. Recruited helpers can work through a construction queue. Cultivation progresses through simple realms and unlocks Bigu Pill availability at Golden Core. Roads and special locations receive a procedural visual layer so map progression becomes visible.

## Systems

- `GhostNightThreatController`: reads time, campfire protection, player stats, and applies ghost pressure only at unprotected night.
- `DaoHeartIllusionOverlay`: shows a procedural hallucination canvas when Dao Heart is zero.
- `HumanEncounterDirector` and `HumanEncounterActor`: spawn procedural humans, expose recruit/refine choices, and enforce passive refinement.
- `SettlementController`, `SettlementWorkOrder`, and `CompanionWorker`: run a small AI work loop and construction queue.
- `PlayerCultivationState` and `CultivationController`: track role route, realm, cultivation progress, and Bigu Pill unlock.
- `WorldPoiRoadLayer`: draws roads and points of interest from `WorldMapData`.
- `SurvivalSystemsHud`: shows the new systems and key controls without cluttering the three-stat HUD.

## Controls

- `Q`: recruit nearest human encounter.
- `V`: refine nearest human encounter.
- `B`: enqueue a campfire work order.
- `T`: cultivate.

## Testing

The first implementation target is `tests/full_survival_slice_test.gd`, which verifies the requested features at system level. Existing tests must keep passing.
