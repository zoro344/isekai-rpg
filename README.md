# Isekai RPG — First Adventure

An original, offline-friendly 2D top-down pixel-art RPG starter project made with **Godot 4** and **GDScript**.

## Included in this release

- Top-down movement with keyboard and on-screen Android controls
- Pixel-style village environment drawn in code
- Four villagers with selectable, branching dialogue
- Rule-based NPC interactions (no AI-generated NPCs)
- NPC roles and authored dialogue
- A simple quest: clear three forest slimes
- Basic melee combat and health
- Gold rewards and a potion shop
- Day clock and quest progress display
- No external APIs, subscriptions, or internet connection required for gameplay

## Important scope note

This is a **playable first adventure**, not the complete large-scale game vision. It does not yet include four-player multiplayer, kingdom simulation, large procedural worlds, advanced crafting, dungeons, or the full progression system. Those need additional development and testing.

## Open and run

1. Install Godot 4.3 or newer.
2. Extract this ZIP.
3. In Godot, choose **Import** and select `project.godot` from this folder.
4. Open the project and press **F6** or **F5** to run.

## Controls

### Keyboard
- WASD or arrow keys: move
- E: talk to a nearby villager
- Space: attack nearby slimes
- Escape: close dialogue

### Android touch controls
Use the on-screen directional buttons, TALK, ATTACK and POTION buttons.

## Gameplay

1. Talk to Rolan, the village guard, near the central fountain.
2. Accept his request.
3. Travel east to find three green slimes.
4. Stand close and attack them.
5. Return to Rolan; the quest completes automatically after the third slime.
6. Visit Mira at the shop to buy healing potions.

## Art direction

The environment uses original, code-drawn pixel-style shapes inspired by the requested colorful top-down fantasy village look: bright grass, warm dirt paths, cozy buildings, trees, flowers, fences, lamp posts and parchment-like UI panels. It does not copy the uploaded reference artwork.

## Build an Android APK

For an Android export, install the Godot export templates and Android build prerequisites, configure an Android export preset in Godot, then export an APK. A GitHub Actions Android build workflow can be added as the project grows.

## Verification

The ZIP contains the complete Godot project source. It has not been run in the Godot editor or tested on a physical Android device in this environment. Please import it into Godot and report any errors so they can be fixed.


## Build APK with GitHub Actions and Termux

This project includes `.github/workflows/android-apk.yml` and `export_presets.cfg`.
Create a GitHub repository named `isekai-rpg`, push this project to its `main` branch,
then open **Actions → Build Android APK**. When the workflow succeeds, open its run,
scroll to **Artifacts**, and download `isekai-rpg-android-apk`.

The workflow uses the Godot CI 4.3 container and exports an ARM64 debug APK.
The build has not been executed or verified in this environment. If the container
image or Android export setup changes, inspect the Actions log and adjust the workflow.


## GitHub Actions Android build

This project includes `.github/workflows/android-apk.yml` and an Android export preset. Push the project to the `main` branch or manually run **Build Android APK** from the repository's Actions tab. If the build succeeds, download the `isekai-rpg-android-apk` artifact from that workflow run.

The workflow uses the Godot 4.3 CI image to match the project's configured feature version. APK export has not been verified in this environment; the first GitHub Actions run is the real build check.
