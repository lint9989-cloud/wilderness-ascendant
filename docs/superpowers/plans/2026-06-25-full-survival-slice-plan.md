# Full Survival Slice Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Implement a rough but playable vertical slice for all explicitly missing systems.

**Architecture:** Add small Godot nodes for each gameplay subsystem, keep world generation pure data, and expose procedural renderers/HUDs for visibility. System tests drive behavior first.

**Tech Stack:** Godot 4.x, statically typed GDScript, SceneTree headless tests, controlled `RandomNumberGenerator`.

---

### Task 1: System Test

**Files:**
- Create: `tests/full_survival_slice_test.gd`

- [ ] Write a failing test covering night ghost pressure, Dao Heart hallucination, human recruit/refine, forced refinement, settlement queue, cultivation, and POI/road rendering.
- [ ] Run it with Godot headless and confirm it fails because the new scripts do not exist.

### Task 2: Night and Dao Heart Feedback

**Files:**
- Create: `scripts/gameplay/ghost_night_threat_controller.gd`
- Create: `scripts/ui/dao_heart_illusion_overlay.gd`
- Modify: `scenes/map/game_map.tscn`

- [ ] Implement unprotected night ghost pressure with campfire protection.
- [ ] Implement procedural hallucination overlay visible at zero Dao Heart.
- [ ] Attach both to `game_map.tscn`.

### Task 3: Human Encounter and Demon Loss of Control

**Files:**
- Create: `scripts/gameplay/human_encounter_actor.gd`
- Create: `scripts/gameplay/human_encounter_director.gd`
- Modify: `scenes/map/game_map.tscn`

- [ ] Spawn deterministic procedural humans.
- [ ] Recruit or refine nearest humans.
- [ ] Automatically refine nearby humans or companions when demon state says it should force refinement.

### Task 4: Settlement Queue and Companion AI

**Files:**
- Create: `scripts/gameplay/settlement_work_order.gd`
- Create: `scripts/gameplay/companion_worker.gd`
- Create: `scripts/gameplay/settlement_controller.gd`
- Modify: `scenes/map/game_map.tscn`

- [ ] Recruited helpers become procedural companion workers.
- [ ] Enqueued campfire orders complete after helper work and place a campfire.

### Task 5: Cultivation and Routes

**Files:**
- Create: `scripts/player/player_cultivation_state.gd`
- Create: `scripts/gameplay/cultivation_controller.gd`
- Modify: `scenes/map/game_map.tscn`

- [ ] Add role routes and cultivation progress.
- [ ] Advance realms through cultivation.
- [ ] Unlock Bigu Pill at Golden Core.

### Task 6: POI/Road Visual Layer and HUD

**Files:**
- Create: `scripts/map/world_poi_road_layer.gd`
- Create: `scripts/ui/survival_systems_hud.gd`
- Modify: `scenes/map/game_map.tscn`

- [ ] Draw generated roads and special locations procedurally.
- [ ] Display concise status for ghost danger, encounters, companions, queue, and cultivation.

### Task 7: Verification

**Files:**
- Modify only tests as needed to match stable public APIs.

- [ ] Run `tests/full_survival_slice_test.gd`.
- [ ] Run all existing `tests/*_test.gd`.
- [ ] Run headless editor and game smoke tests.
