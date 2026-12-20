# VOXELIUM — sound direction

## Wilderness ambience
Build a layered, spatial audio mix rather than one looping background track.

- Forest bed: quiet wide stereo wind through canopy, distant birds at irregular intervals, subtle insect ambience.
- Trees: branch and leaf rustle that swells with gusts; local 3D emitters near tree clusters, not a constant loud loop.
- Camp: close crackling fire, occasional ember pops and soft wood movement, spatialized at the campfire.
- Water: gentle shoreline/lake movement, quieter away from the water.
- Player: soft footstep variations by surface (soil, grass, stones, wood), clothing/backpack movement while walking, stronger breath while sprinting.
- Interaction: distinct quiet pickup sounds for branches and berries, restrained UI sounds.
- Story: dialogue recorded or generated as separate voice lines with subtitles; keep the opening scene mostly environmental sound and natural pauses.

## Implementation requirements
- Use AudioStreamPlayer for non-positional music/UI and AudioStreamPlayer3D for world sources.
- Use Ogg Vorbis or WAV source assets with loop points checked; keep ambience loops seamless.
- Randomize intervals and choose among several variants to avoid obvious repetition.
- Apply distance attenuation, bus routing (Master, Ambience, SFX, Dialogue, Music), and separate volume sliders.
- Do not ship ripped Source 2 or other commercial-game audio. Use original recordings or assets with a license that explicitly permits redistribution in a game.
- Add low/medium/high ambience density settings so the forest remains performant and not sonically crowded.

## Current status
This is the sound design and implementation specification. Actual audio files, mixer buses, and in-game playback are not yet integrated or verified.