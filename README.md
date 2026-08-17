# MistBound

Proiect Unity, devlog pentru canalul de YouTube.

## Setup
- Unity 6000.3.9f1
- Input System (new), AI Navigation, Timeline, Visual Scripting

## Scene
- `00_LoadingScene` — loading screen (bară progres, %, animație dots) → tranziție spre `01_Base`
- `01_Base` — scena de joc

## Ce e implementat
- **LoadingScreen.cs** — încarcă `01_Base` async, cu timp minim de afișare
- **PlayerMovement.cs** — mișcare player pe `CharacterController`, input relativ la cameră, rotație spre direcția de mers, gravitate
- **CameraFollow.cs** — cameră care urmărește player-ul (`SmoothDamp`)

## Assets
- Prefab-uri: `Ground_Chunk` (teren), `Player`
- 1 material, texturi de bază, 1 UI sprite

## Status
Schelet inițial: player se mișcă, camera urmărește, loading screen funcțional. Fără mecanici de gameplay, inamici sau teren generat încă.

## Episoade YT (devlog)

- **Ep. 3** — Teren + sistem de grid, în 3 pași:
  1. **Teren** — ștergere teren vechi (36x `Ground_Chunk`), plane nou 250x250
  2. **Script** — sistem de grid pentru snap (celule de 5x5, folosit la plasarea pereților/podelelor)
  3. **ShaderGraph** — grid vizual procedural (fără textură externă), aplicat pe teren, celulă 5x5

## De făcut
-
