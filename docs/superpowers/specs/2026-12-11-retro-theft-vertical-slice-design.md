# Retro Theft — Vertical Slice Design

## Intent
A small, top-down angled (GTA 1/2 style camera) 2.5D pixel-art crime sandbox, riding the GTA 6 hype. First milestone is a few-weeks vertical slice: one neighborhood, enough systems to test what we can pull off, then decide how far to grow.

## Goals
- **Driving feel is priority #1**: arcade grip, handbrake drift, weight on collisions, camera zooms out with speed.
- Core loop: walk → steal car → cruise → cause chaos → police chase → rob a shop → escape.
- "Wow" visuals without realism: pixel art + dynamic 2D lighting (headlights, neon, police strobes, night).

## Non-goals (this slice)
Story/missions, multiple districts, save system, multiplayer, audio polish, final art (placeholder pixel art is fine).

## Anti-goals
- Driving that feels floaty or physics-sim heavy — fail even if everything else works.
- Scope creep before the core loop is fun.

## Decisions (Claude's calls, user may override)
- **Engine: Godot 4.5 (GDScript).** Free, native 2D lights + normal-mapped sprites for the lighting look, fast iteration, Windows export. Unity is heavier for 2D; a web framework (Phaser) lacks good 2D lighting.
- Tests: GUT addon for pure logic (car model, wanted system, robbery).
- Car physics: custom model on `CharacterBody2D` (velocity split into forward/lateral, lateral grip reduced on handbrake) — easier to tune than RigidBody2D.
- Map: one ~4×4 block neighborhood built with TileMapLayer, Vice-City-like palette, night by default.

## Slice content
Player on foot (move, enter/exit/steal car), 2 car types, pedestrians that wander and flee, a pistol, wanted level 0–3 stars, police cars that chase and try to ram, one robbable shop, HUD (cash, stars), day/night toggle.

## Left to the builder
Tuning numbers, art, exact map layout.
