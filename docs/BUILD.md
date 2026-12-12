# Build

| Component | Version |
| --- | --- |
| Godot | 4.8-stable (`4.8.stable.official.6b1d9928d`) |
| Export templates | 4.8.stable |
| JDK | Temurin 17 |
| Android SDK | platforms;android-36, build-tools;36.1.0 |

```sh
export JAVA_HOME=/path/to/jdk17
export ANDROID_HOME=/path/to/android-sdk
godot --headless --path . --import
godot --headless --path . --export-release "Android" build/game.apk
```

The export needs `rendering/textures/vram_compression/import_etc2_astc=true` in project.godot, a
release keystore in the preset, and the editor settings pointing at the SDK and JDK.

Headless checks:

```sh
godot --headless --path . --quit-after 300
godot --headless --path . --script res://tests/movement_test.gd
```
