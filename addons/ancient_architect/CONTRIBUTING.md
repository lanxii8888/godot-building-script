# Contributing

Issues and pull requests are welcome. Keep changes independent of any host game's map data, assets, and absolute file paths.

## Development setup

1. Use a Godot 4.7.x Windows x86_64 project.
2. Install this folder as `addons/ancient_architect`.
3. Enable the plugin in Project Settings and open `samples/demo.tscn` to inspect generated presets.

## Validation

Run the generator tests in the host project's root:

```powershell
$godot = 'C:/path/to/Godot_v4.7-stable_win64_console.exe'
& $godot --headless --path . --script res://addons/ancient_architect/tests/test_generator.gd
& $godot --headless --path . --script res://addons/ancient_architect/tests/test_european.gd
```

The editor integration suite is `tests/test_editor.gd`. It exercises plugin dock setup, generation into an open scene, recipe updates, and undo/redo. Review `docs/usage-and-test-report.html` and `native/BUILD-VALIDATION.md` for the current tested scope and known warnings.

## Native code

The extension uses Godot's GDExtension C interface and C++17. It does not require `godot-cpp`. Build instructions and the current platform limits are in `native/README.md`. Do not replace the bundled native library unless the corresponding target build has been validated.

## Pull requests

- Include or update tests for behavior changes.
- Keep generated resources and machine-specific build output out of commits.
- Update the README or changelog when user-facing behavior or compatibility changes.
- State the Godot version, operating system, architecture, and test commands used.
