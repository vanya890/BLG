# Design Studio

A standalone visual workbench for reviewing the game's procedural 2D designs.

## Launch

1. Open the Godot project.
2. Open `res://tools/design_studio.tscn`.
3. Run the scene (F6).

The workbench can preview:
- Items and artifacts, including basic upgrades.
- The four weapon models.
- Every current enemy archetype.
- All playable characters.

## Controls

- Category and design selectors switch the preview.
- Scale and rotation inspect silhouettes at different sizes and angles.
- Tint helps check palette variants and contrast.
- Transparent-background export produces an asset without the preview backdrop for further editing in an image editor.
- Art-review notes are stored in the JSON preset with the presentation overrides and source-script reference.
- Animation can be paused to inspect individual poses.
- `Загрузить preset` imports a previously exported JSON preset.
- `Экспорт PNG + JSON` exports a rendered preview and a reusable preset.

Exports are written to:

`user://design_exports/`

Each preset stores category, stable design ID, display name, preview resolution, scale, rotation, tint, animation state and source scene. The PNG is a 768×768 capture from the preview viewport. Headless runs can validate JSON metadata but cannot produce a rendered PNG; use a graphical Godot session for image export.

## Current scope

This is the first visual review/export pass, not yet a full polygon editor. The original geometry remains in the corresponding GDScript drawing modules. The exported JSON preserves presentation overrides and stable references, so visual review and repeatable presentation variants do not require editing gameplay data.

## Validation

- `tests/test_design_studio.gd` validates category switching, enemy preview creation, preset export and metadata round-trip.
- `tests/test_combat_patterns.gd` validates weapon patterns and projectile collision behaviour.
