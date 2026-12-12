# Toolchain + AI Art Pipeline Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** All tools installed and an AI→palette→Godot art pipeline working end to end on one test sprite.

**Architecture:** System tools via winget/pip. Claude gets Godot and PixelLab access through MCP servers. A single Python script `tools/normalize.py` turns raw AI images into game-ready, palette-locked sprites plus normal maps.

**Tech Stack:** Godot 4.8, Git LFS, Python 3.12+, Pillow, pytest, PixelLab (API/MCP), Laigter.

**Spec:** `docs/superpowers/specs/2026-12-11-toolchain-and-ai-art-pipeline-design.md`

## Global Constraints
- Secrets: `PIXELLAB_API_KEY` user env var only; never written to any repo file. `.gitignore` includes `.env`.
- Third-party MCP servers: read source before install; report anything suspicious to user and stop.
- LFS patterns: `*.png *.aseprite *.wav *.ogg`.
- Sizes: tiles 16×16, cars 32×32 per direction, characters 32×32 (changed from 16×24 on 2026-12-12: AI sprites lost detail when squashed). Nearest-neighbor only.
- Palette file `art/palette.hex`: one `RRGGBB` per line, ~32 colors, approved by user.
- Paid steps (PixelLab plan) need explicit user confirmation after Claude shows current pricing.

## Review Focus
- Image with transparency: alpha must stay binary (0/255), transparent pixels never palette-mapped — Task 4 `test_alpha_binarized`.
- Source not a multiple of target size (e.g. 1024×1024 AI output → 32×32): downscale cleanly, no blur colors — Task 4 `test_output_colors_subset_of_palette`.
- Outline must not overwrite existing dark edge or bleed outside canvas — Task 4 `test_outline_only_on_transparent_neighbors`.
- Fully transparent image: script must not crash — Task 4 `test_empty_image`.
- Re-running normalize on an already-normalized file is idempotent — Task 4 `test_idempotent`.

---

### Task 0: Studio workflow (GitHub)
Remote: `https://github.com/cemcandan01/retroTheftAuto.git` (already pushed, `main`).
**Files:** Create `.github/workflows/ci.yml`, `.github/pull_request_template.md`.
- [ ] **Step 1:** CI on push/PR: job `tools` runs `pip install -r tools/requirements.txt && pytest tests/tools -q`; job `godot` (added once Godot project exists) runs GUT headless via `chickensoft-games/setup-godot` with version `4.8.0`. Jobs skip when their folders are absent.
- [ ] **Step 2:** Branch protection on `main`: require PR + passing CI (`gh api` PUT `repos/cemcandan01/retroTheftAuto/branches/main/protection`). If the free plan rejects it on the repo's visibility, report to user.
- [ ] **Step 3:** One GitHub issue per task in both plans, labeled `pipeline` / `vertical-slice`; milestone `Vertical Slice`.
- [ ] **Step 4: Verify:** a test PR shows the CI check running green.

### Task 1: System tools
**Files:** Create `.gitattributes`, `.gitignore`, `tools/requirements.txt` (`pillow`, `numpy`, `pytest`).
- [ ] **Step 1:** `winget install GodotEngine.GodotEngine`, `winget install GitHub.GitLFS`, Python if `python --version` < 3.12 (`winget install Python.Python.3.12`).
- [ ] **Step 2:** `git lfs install`; write LFS patterns to `.gitattributes`; `.gitignore`: `.godot/ export/ .env __pycache__/`.
- [ ] **Step 3:** `python -m venv .venv` then `.venv/Scripts/python -m pip install -r tools/requirements.txt` (system Python needs admin).
- [ ] **Step 4: Verify:** `godot --version` → `4.8.`; `git lfs version` OK; `python -c "import PIL, numpy"` exits 0.
- [ ] **Step 5:** Commit `chore: toolchain`.

### Task 2: Godot MCP for Claude
- [ ] **Step 1:** Pick the most-used Godot MCP server (e.g. Coding-Solo/godot-mcp); clone to `C:\Users\cemor\tools\godot-mcp`, read its source (network calls, file writes, shell exec scope). Report findings to user.
- [ ] **Step 2:** Build per its README; register: `claude mcp add godot -- node <path>/build/index.js` with `GODOT_PATH` set to the winget godot exe.
- [ ] **Step 3: Verify:** after Claude Code restart, the godot tools list and `get_godot_version` returns `4.8.x`.

### Task 3: PixelLab access
- [ ] **Step 1:** Check pixellab.ai current pricing/API/MCP docs; show user; user picks plan, creates account, sets `PIXELLAB_API_KEY` with `setx` themselves.
- [ ] **Step 2:** Register PixelLab MCP (`claude mcp add` per their docs, key read from env). If none exists, add `tools/pixellab_client.py` with `generate(prompt: str, size: tuple[int,int], out: Path, style_ref: Path | None) -> Path`.
- [ ] **Step 3: Verify:** generate "top-down red sports car, 32x32" into `art/source/test_car.png`; file exists, is PNG.

### Task 4: normalize.py
**Files:** Create `tools/normalize.py`, `tests/tools/test_normalize.py`, `tests/tools/fixtures/` (small generated images inside tests).

**Interfaces:**
- Produces: `load_palette(path: Path) -> list[tuple[int,int,int]]`; `normalize(img: Image.Image, size: tuple[int,int], palette: list) -> Image.Image` (RGBA); `add_outline(img: Image.Image, color: tuple[int,int,int]) -> Image.Image` (darkest palette color); `normal_map(img: Image.Image) -> Image.Image` (Sobel on luminance, alpha copied); CLI `python tools/normalize.py <src> --kind {tile,car,character} [--out art/]` writes `<name>.png` and `<name>_n.png`. Kind→size: tile 16×16, car 32×32, character 32×32.
- [ ] **Step 1: Failing tests:** `test_output_colors_subset_of_palette` (random-noise 1024² → 32² all opaque colors ∈ palette), `test_output_size`, `test_alpha_binarized`, `test_outline_only_on_transparent_neighbors` (a 3×3 opaque block centered in 7×7 → outline pixels exactly the 16 ring cells, interior unchanged), `test_empty_image`, `test_idempotent`, `test_normal_map_flat_is_up` (uniform image → normal pixels ≈ (128,128,255)).
- [ ] **Step 2:** `pytest tests/tools -q` → FAIL (import error).
- [ ] **Step 3:** Implement. Downscale: box-filter then nearest-color mapping in RGB (numpy argmin over palette); alpha threshold 128.
- [ ] **Step 4:** `pytest tests/tools -q` → 7 passed.
- [ ] **Step 5:** Commit `feat: art normalize pipeline`.

### Task 5: Palette, Laigter, style anchors, Godot import check
- [ ] **Step 1:** Propose 32-color neon-night palette → `art/palette.hex`; render a swatch PNG and show user; adjust until approved.
- [ ] **Step 2:** Install Laigter (GitHub release zip to `C:\Users\cemor\tools\laigter`); compare its normal map vs script fallback on the test car; keep whichever user prefers (document choice in spec).
- [ ] **Step 3:** Generate one car, one character, one building via PixelLab, normalize, show user; approved ones go to `art/style/` as style anchors.
- [ ] **Step 4: Verify:** a throwaway Godot scene with the car as `CanvasTexture` (diffuse + normal) under a `PointLight2D` renders lit with crisp pixels; screenshot to user.
- [ ] **Step 5:** Commit `feat: palette + style anchors`.
