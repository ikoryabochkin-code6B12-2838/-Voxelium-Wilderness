# Remote development workflow

## Prototype architecture
- Three.js for real-time 3D rendering.
- WebGL2 baseline for broad desktop compatibility; WebGPU is a later evaluation target.
- Electron as the Windows desktop shell.
- Vite for bundling and GitHub Actions on Windows runners for installer builds.

## Important limits
- A successful cloud build proves packaging, not that the game runs correctly on the owner's GPU.
- The first forest is a procedural visual prototype, not a finished open-world game.
- Production-quality vegetation, terrain, character animation, sound, and environment assets need dedicated creation and testing.
- Maximum-quality settings must be profiled on target hardware; no fixed frame rate is promised.

## Build
GitHub Actions runs npm install and npm run dist:win, then uploads the Windows installer as a workflow artifact for 14 days. The owner does not need Node.js, Electron, or a game editor to download the installer.

## Milestones
1. Stabilize the forest scene and navigation.
2. Add gathering and interaction.
3. Add inventory, crafting, and shelter placement.
4. Add weather, time-of-day, and audio.
5. Replace procedural placeholders with optimized production assets.
6. Profile on target hardware and tune quality presets.