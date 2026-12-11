# Retro Theft Vertical Slice Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A playable one-neighborhood top-down crime sandbox with great-feeling driving, police chases, and dynamic pixel-art lighting.

**Architecture:** Godot 4.5 project. Gameplay rules live in small pure `RefCounted` scripts (`CarModel`, `WantedSystem`, `Robbery`) unit-tested with GUT; scene scripts (`Car`, `Player`, `Police`) are thin and call them. An autoload `Game` holds cash and the wanted system.

**Tech Stack:** Godot 4.5.x stable, GDScript, GUT 9.x, Git.

**Spec:** `docs/superpowers/specs/2026-12-11-retro-theft-vertical-slice-design.md`

## Global Constraints
- Godot 4.5.x, GDScript only, typed GDScript (`var x: float`).
- Base resolution 640×360, `stretch/mode = viewport`, nearest filtering (pixel-perfect).
- Folders: `scripts/core/` (pure logic), `scenes/`, `art/`, `tests/`.
- Input actions: `move_up/down/left/right`, `accelerate`, `brake`, `steer_left`, `steer_right`, `handbrake` (Space), `interact` (E), `shoot` (LMB), `toggle_daynight` (N).
- Tests run headless: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`.

## Review Focus
- Car hitting a wall at full speed: must stop/bounce, never tunnel through or get stuck — covered in Task 3 test `test_wall_bounce_reduces_speed`.
- Steering while stationary: car must not rotate in place — Task 2 `test_no_turn_when_stopped`.
- Wanted level never exceeds 3 or goes below 0 — Task 4 `test_clamped`.
- Leaving shop mid-robbery: robbery cancels, no cash — Task 6 `test_cancel_pays_nothing`.
- Exiting a car while moving fast: player spawns beside car, not inside a wall — manual check in Task 3.

---

### Task 1: Project setup + test harness

**Files:** Create `project.godot`, `addons/gut/` (from GUT release), `tests/test_smoke.gd`, `.gitignore` (`.godot/`, `export/`).

- [ ] **Step 1:** Install Godot: `winget install GodotEngine.GodotEngine` (verify `godot --version` prints `4.5.`).
- [ ] **Step 2:** Create project per Global Constraints (resolution, stretch, nearest filter, input map). Add GUT to `addons/gut` and enable plugin.
- [ ] **Step 3:** `tests/test_smoke.gd`: `func test_truth(): assert_true(true)`.
- [ ] **Step 4:** Run the test command. Expected: `1 passed`.
- [ ] **Step 5:** `git add -A && git commit -m "chore: godot project + GUT"`

### Task 2: CarModel (driving feel core)

**Files:** Create `scripts/core/car_model.gd`, `tests/test_car_model.gd`

**Interfaces:**
- Produces: `class_name CarModel extends RefCounted`; exports `max_speed: float = 260`, `accel: float = 400`, `brake_force: float = 600`, `turn_rate: float = 3.2` (rad/s at full grip), `grip: float = 8.0`, `drift_grip: float = 1.5`; `func step(velocity: Vector2, heading: float, throttle: float, steer: float, handbrake: bool, dt: float) -> Dictionary` returning `{"velocity": Vector2, "heading": float}`.

- [ ] **Step 1: Failing tests** in `tests/test_car_model.gd`:
  - `test_accelerates_forward`: from zero, throttle 1, 1s of 60 steps → speed > 0 and velocity direction ≈ heading (dot > 0.99).
  - `test_capped_at_max_speed`: 10s throttle → `velocity.length() <= max_speed + 0.01`.
  - `test_no_turn_when_stopped`: zero velocity, steer 1 → heading unchanged.
  - `test_handbrake_keeps_more_lateral_slide`: car at speed 200, steer 1 for 0.5s; lateral speed with handbrake > lateral speed without.
  - `test_brake_stops`: speed 200, brake (throttle -1) 2s → speed < 5 and not reversed past -60.
- [ ] **Step 2:** Run tests. Expected: FAIL (CarModel not found).
- [ ] **Step 3:** Implement `step`. Algorithm: forward = `Vector2.from_angle(heading)`; split velocity into forward and lateral components; turn amount scaled by `clamp(forward_speed / 80, -1, 1)` (reverses when backing up); apply throttle along forward; decay lateral by `exp(-g * dt)` with `g = drift_grip if handbrake else grip`; clamp forward speed to `[-max_speed*0.3, max_speed]`; add rolling drag 0.5/s.
- [ ] **Step 4:** Run tests. Expected: 5 passed.
- [ ] **Step 5:** Commit `feat: arcade car model`.

### Task 3: Car scene, player, enter/steal, camera

**Files:** Create `scenes/car.tscn` + `scripts/car.gd`, `scenes/player.tscn` + `scripts/player.gd`, `scripts/game_camera.gd`, `scenes/test_track.tscn`, `tests/test_car_collision.gd`

**Interfaces:**
- Consumes: `CarModel.step`.
- Produces: `Car extends CharacterBody2D` with `var driver: Node = null`, `signal entered(by)`, `func enter(p: Node)`, `func exit() -> Vector2` (returns free spot beside car, checked with `PhysicsDirectSpaceState2D.intersect_point`, tries left, right, back); `Player extends CharacterBody2D`, speed 90, `func is_driving() -> bool`; `GameCamera extends Camera2D` follows target, `zoom = lerp(1.0, 0.7, speed / max_speed)`.

- [ ] **Step 1: Failing test** `test_wall_bounce_reduces_speed`: instance car in a scene with a StaticBody2D wall, drive into it at 250 for 1s → car x never past wall and speed < 100.
- [ ] **Step 2:** Run, expect FAIL.
- [ ] **Step 3:** `car.gd`: in `_physics_process` read input only when `driver` is the player, call model, `move_and_slide()`; on collision reflect velocity by normal × 0.4 and trigger camera shake proportional to impact. Tire skid marks: `Line2D` trail while lateral speed > 60. Player presses `interact` within 24px of a car → `enter`; a car with an NPC driver gets the NPC ejected (steal) and `Game.wanted.add_heat(1)` (requires Task 4 — execute Task 4 before Task 3).
- [ ] **Step 4:** Run tests, expect pass. Manual: drive in `test_track.tscn`, drift around a corner, exit at full speed — player appears beside car, not in a wall.
- [ ] **Step 5:** Commit `feat: drivable car, player, camera`.

### Task 4: Game autoload + WantedSystem

**Files:** Create `scripts/core/wanted_system.gd`, `scripts/game.gd` (autoload `Game`), `tests/test_wanted.gd`

**Interfaces:**
- Produces: `class_name WantedSystem extends RefCounted`: `var stars: int`, `signal stars_changed(stars: int)`, `func add_heat(amount: float)`, `func tick(dt: float, seen_by_police: bool)`. Heat thresholds: 1★ ≥1, 2★ ≥4, 3★ ≥8; heat capped 12; when not seen, heat decays 0.5/s after 5s unseen. `Game`: `var cash: int = 0`, `var wanted := WantedSystem.new()`, `signal cash_changed(cash: int)`, `func add_cash(n: int)`.
- [ ] **Step 1: Tests:** `test_heat_to_stars` (add 4 → 2 stars), `test_clamped` (add 100 → 3 stars; decay long → 0, never negative), `test_no_decay_while_seen`, `test_decay_after_unseen_5s`.
- [ ] **Step 2:** Run, FAIL. **Step 3:** Implement. **Step 4:** Run, pass.
- [ ] **Step 5:** Commit `feat: wanted system`.

### Task 5: Neighborhood map, lighting, pedestrians, traffic

**Files:** Create `scenes/city.tscn` (main scene), `art/` placeholder tiles (16×16) with normal maps, `scenes/pedestrian.tscn` + `scripts/pedestrian.gd`, `scripts/traffic_car.gd`, `scripts/day_night.gd`

- [ ] **Step 1:** Build ~4×4 block map with `TileMapLayer` (roads, sidewalks, buildings as collision), NavigationRegion2D for roads and sidewalks. Buildings drawn as tall sprites with y-sort to fake the 2.5D angle.
- [ ] **Step 2:** Lighting: `CanvasModulate` night tint `#2a2a55`; `PointLight2D` headlights (cone texture) on cars, neon signs, street lamps with shadows (`LightOccluder2D` on buildings). `day_night.gd` toggles tint on `toggle_daynight`.
- [ ] **Step 3:** Pedestrians wander sidewalk nav points; on gunshot/nearby crash within 120px they flee and `Game.wanted.add_heat(0.5)` if hit. Traffic cars follow road path loops with an NPC driver (stealable via Task 3).
- [ ] **Step 4:** Manual verify: 20 peds + 6 traffic cars at ≥60 FPS (Godot monitor), night looks lit, cars stealable.
- [ ] **Step 5:** Commit `feat: neighborhood, lighting, pedestrians, traffic`.

### Task 6: Pistol, robbery, HUD

**Files:** Create `scripts/core/robbery.gd`, `tests/test_robbery.gd`, `scenes/shop.tscn` + `scripts/shop.gd`, `scripts/pistol.gd`, `scenes/hud.tscn` + `scripts/hud.gd`

**Interfaces:**
- Produces: `class_name Robbery extends RefCounted`: `const DURATION := 4.0`, `const PAYOUT := 500`, `func tick(dt: float, player_inside: bool) -> int` (returns payout once on completion, else 0), `var progress: float`, `var cooldown: float` (60s after success).
- [ ] **Step 1: Tests:** `test_pays_after_duration` (4s inside → 500 exactly once), `test_cancel_pays_nothing` (2s inside, leave, 3s → 0 and progress reset), `test_cooldown_blocks`.
- [ ] **Step 2:** Run, FAIL. **Step 3:** Implement; shop calls `Game.add_cash` and `Game.wanted.add_heat(4)` on start. Pistol: on foot, hitscan ray to mouse, muzzle flash light, `add_heat(1)` per shot near peds. HUD: cash, stars, robbery progress bar.
- [ ] **Step 4:** Run tests pass; manual rob shop.
- [ ] **Step 5:** Commit `feat: pistol, robbery, HUD`.

### Task 7: Police

**Files:** Create `scenes/police_car.tscn` + `scripts/police_car.gd`, `scripts/police_spawner.gd`

**Interfaces:** Consumes `CarModel`, `Game.wanted`.
- [ ] **Step 1:** Spawner keeps `stars * 2` police cars alive, spawning off-screen on road nav points; despawn at 0★ when off-screen.
- [ ] **Step 2:** Police AI drives with `CarModel` (steer toward `NavigationAgent2D` next point, full throttle, handbrake if angle > 60°); within 60px of player car it aims to ram. Red/blue alternating `PointLight2D` at 4 Hz. Raycast line-of-sight feeds `Game.wanted.tick(dt, seen)`.
- [ ] **Step 3:** Busted: player on foot and police within 20px for 1.5s → lose 50% cash, wanted reset, respawn at map spawn.
- [ ] **Step 4:** Manual: get 3★, survive/escape a chase, lose them after hiding; get busted once.
- [ ] **Step 5:** Commit `feat: police chase`.

### Task 8: Feel pass + Windows build

- [ ] **Step 1:** Playtest 15 min; tune `CarModel` exports, camera zoom, shake. Record final values in spec.
- [ ] **Step 2:** Export Windows build to `export/RetroTheft.exe`; launches and full loop works (steal → chaos → rob → chase → escape).
- [ ] **Step 3:** All tests pass. Commit `chore: tuning + windows export`.
