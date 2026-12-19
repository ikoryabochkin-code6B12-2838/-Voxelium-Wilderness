# VOXELIUM: WILDERNESS — Godot edition

This folder contains the new Godot 4.8 game prototype. The existing Electron/Three.js launcher remains untouched at the repository root.

## Current prototype

- Procedural forest environment, distant hills, lake, camp and firelight.
- Main menu, first-person controller and a first meeting with Mira.
- Basic inventory panel and episode/story information.
- Windows x86_64 export preset.

## Controls

- WASD — move
- Mouse — look around
- Shift — run
- Alt — slow walk
- Ctrl — crouch
- E — inventory
- F — talk to Mira
- M — map information
- Esc — release mouse / pause

## Build

The GitHub Actions workflow `.github/workflows/build-godot-windows.yml` downloads the official Godot 4.8 stable editor and export templates, then creates a Windows executable. No local Godot installation is required to build the project in CI.

The current scene is an early playable prototype made from procedural geometry. Production-quality character models, authored animations, detailed terrain assets, voice acting, save slots and a full quest system are future milestones.
