# Poly Town — Third Person (workflow)

Saved from the most recently worked-on project:
`C:\Users\jcdeb\Documents\Codex\2026-12-20\co\outputs\Poly_Town_Game`

## Open the game
- Engine: Godot 4.8 (installed via winget)
- Open with the project manager, or run:
  `Godot_v4.8-stable_win64.exe --path "<this folder>" --editor`
- Running `--path <folder>` without `--editor` starts the game; add `--editor` to edit.
- Main scene: `res://main.tscn`; most recently edited scene: `poly_town.tscn`.

## Godot MCP (live editor control)
- Server: `godot-editor-mcp` (stdio) at `C:\Users\jcdeb\.local\bin\godot-editor-mcp.exe`
- Bridge: `ws://localhost:9080`, add-on `addons/godot_mcp` (enabled in `project.godot`)
- OpenCode config: global `C:\Users\jcdeb\.config\opencode\opencode.json`, workspace override in `C:\Users\jcdeb\Documents\Default Project\opencode.json`
- Verify with the `godot_health_check` tool; expect `bridge_connected: true`, `editor_status: "ready"`.
- Only one Godot MCP server may bind port 9080; a duplicate server in another OpenCode session is disabled in `C:\Users\jcdeb\opencode.json`.

## Blender MCP
- Official Blender Lab MCP at `C:\Users\jcdeb\blender_mcp`, add-on v1.0.3 auto-starts on `localhost:9876`.
- Keep Blender open to use its live-scene tools.

## Notes
- `project.godot.bak` is the backup made before enabling the MCP plugin.
- Earlier duplicate copies of the add-on under nested `Poly_Town_Game` folders were removed from the source project because they broke Godot's script class cache. This copy contains only the single working add-on.
