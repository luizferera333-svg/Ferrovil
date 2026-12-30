# Ferrovale — Unity Android

Unity 6 project foundation for the Android remake of Ferrovale.

## Current starter
- Runtime-generated terrain and rock deposits.
- First-person player controller with basic touch-look and movement.
- Starter miner and smelter props.
- Basic conveyor placement mode.

## Build
The GitHub Actions workflow is `.github/workflows/unity-android.yml`.
It requires a valid Unity Personal/Pro license string stored as the repository secret
`UNITY_LICENSE`. Then run the workflow manually from GitHub Actions.

This is an early playable foundation, not a finished game. Models, PBR texture packs,
production simulation, save system, polished mobile controls and performance profiling
are still pending.
