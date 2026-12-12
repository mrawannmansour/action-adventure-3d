# action-adventure-3d

Technical foundation for a 3D third-person action adventure on Android, built with **Godot 4.8**.

Status: **foundation only**. No game design, story, mechanics or content decisions have been made;
those wait for the owner's approval of a design document.

## What exists
- Clean Godot 4.8 project, mobile renderer, ETС2/ASTC import enabled
- Third-person camera rig (SpringArm3D, orbit by drag, smooth follow)
- CharacterBody3D controller: camera-relative movement, acceleration, turning, jump, gravity
- Touch controls: left-half virtual joystick, right-half camera drag, JUMP button
- Android export preset (arm64, minSdk 24, targetSdk 36, signed release keystore)
- Headless smoke test and a movement regression test

## Layout
```
project.godot            Godot project
scenes/main.tscn         test arena: ground, crates, player, camera rig, HUD
scripts/game.gd          input routing (joystick, camera drag, jump)
scripts/player.gd        movement, turning, jump
scripts/camera_rig.gd    third-person orbit + follow
scripts/hud.gd           on-screen stick
tests/movement_test.gd   headless check that input moves the character
```

## Build
See docs/BUILD.md. Same toolchain as the archived project: JDK 17, Android SDK 36,
Godot 4.8-stable with Android export templates.
