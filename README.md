# Brotato-Like Game

A stylized low-poly wave-survival arena prototype built with **Godot 4.7.2**.

## Play

- **Game page:** https://vanya890.github.io/BLG/
- **Direct browser build:** https://vanya890.github.io/BLG/game/

The browser build is published automatically to GitHub Pages after every push to `main`.

## Current prototype

- Wave-based arena survival, enemies and bosses.
- Automatic combat and several weapon modes.
- Level-up choices, materials and shop.
- Artifact collection and persistent run inventory.
- Player equipment visuals and backpack UI (`I`).
- Run save/continue support.

## Build locally

1. Install Godot **4.7.2 stable** and matching export templates.
2. Open the project in Godot.
3. Select **Project → Export → Web** or run:

```powershell
& 'S:\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path . --export-release Web public/game/index.html
```

The Web export preset is stored in `export_presets.cfg`. GitHub Actions performs the Web export and deploys the result to Pages.

## Development notes

See [PROJECT_STATUS.md](PROJECT_STATUS.md), [ART_DIRECTION.md](ART_DIRECTION.md), and [BOT_PLAYTEST.md](BOT_PLAYTEST.md).
