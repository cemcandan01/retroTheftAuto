# Toolchain + AI Art Pipeline — Short Design

## Intent
User has no drawing skills and found code-generated art unsatisfying in past games. Set up the tools needed before Task 1 of the vertical slice plan, including an AI pipeline that produces pixel art and imports it consistently into the game.

## Approaches
- **A) Pixel-art AI service (PixelLab) + normalize script — CHOSEN.** Native pixel art, 8-direction rotations, animations, tilesets, style reference; Claude can drive it via API/MCP. Monthly cost.
- B) General image AI + normalize script — cheap, but inconsistent rotations/animation; bad for cars.
- C) Code-generated art — rejected by user (past games didn't reach the look). Used **only for throwaway placeholders**, never for shipped art.

## What gets installed
- Godot 4.8 (winget), GUT (per project, Task 1), Git LFS (`*.png *.aseprite *.wav *.ogg`).
- Godot MCP server for Claude (third-party; Claude reads its code before installing).
- PixelLab account + API key (user creates account; key stored in env var `PIXELLAB_API_KEY`, never committed) and its MCP server for Claude, if available; otherwise Python API client.
- Laigter (normal maps).
- Python 3 + Pillow for the normalize script.

## Pipeline
`art/source/` (raw AI output, git-LFS) → `tools/normalize.py` → `art/` (game-ready):
1. Quantize to the fixed game palette `art/palette.hex` (single source of truth, ~32 colors, neon/Vice-City night).
2. Enforce size grid (16px tiles; cars 32×32 per direction; characters 32×32 (changed from 16×24 on 2026-12-12: AI sprites lost detail when squashed)) with nearest-neighbor only.
3. Add 1px dark outline where missing.
4. Generate normal map (Laigter CLI if headless works, else a Sobel-based fallback in the script) → `<name>_n.png`.
   - Decision (2026-12-12): Laigter 1.14.0 headless (`laigter.exe --no-gui -d <png> -n`) chosen; the Sobel script map is high-frequency noise under light. Script map stays only as fallback.
5. Godot imports with filter off; a `CanvasTexture` pairs diffuse + normal.

Style consistency: first approved "style anchor" images (one car, one character, one building) are kept in `art/style/` and passed as style reference to every later PixelLab request.

## Left to the builder
Exact palette colors (proposed by Claude, approved by user visually), PixelLab plan tier (verify current pricing before user pays).
