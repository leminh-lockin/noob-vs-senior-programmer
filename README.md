# Noob vs Senior Programmer

Race a friend to an Accepted Python submission, then spend the advantage in a Roblox arena duel.

## The Problem

Solo algorithm drills can get repetitive. Code Duel gives both players the same small programming problem and puts the winner of that race in the arena with a stronger opening move.

The original [project plan](PROJECT_DESIGN.md) used multiple-choice questions and a difficulty-based attack unlock. The current build uses one shared Python problem per round and awards Overclock to the earliest accepted submission. The duel now uses a best-of-three format.

## How It Works

1. **Join Duel.** Two queued players spawn at the arena terminals and get the same statement, constraints, samples, and Python starter code.
2. **Write and judge.** Run the public samples or submit for the full test set. The earliest submission that passes wins by server receipt time. Once the first Accepted verdict arrives, the other player has up to 12 seconds to finish. An earlier submission can still win if its verdict arrives later.
3. **Fight.** The first Accepted submission earns one Overclock. Every Accepted submission also unlocks a weapon, and faster solves earn better ones: 30 seconds or less gives the Legendary Recursion Staff (Stack Overflow bolts), 55 seconds or less gives the Epic Lambda Blade (Lambda Lunge), and any later Accepted gives the Rare Debug Hammer (Ground Slam). No solve means bare fists. Both players can strike, throw a heavy attack, dash, or block. Time a guard just before a hit to earn a counter. Successive strikes build a short combo bonus. Higher HP wins at the bell. The duel ends at two wins or after three rounds.
4. **Rematch or practice.** Queue again from the results. Debug Pit and Stack Yard alternate. Solo Practice runs the same judge without a rival or timer. The three Compiler bot difficulties let one player run a full duel against an opponent that codes, strafes, blocks, and dashes.

![Editor, match server, Python judge, and combat architecture](system-diagram.svg)

## Run Locally

On Windows, double-click **Play-Code-Duel.cmd** to start the local judge and open Studio. In a one-player Studio test, choose **Quick Spar** for an immediate one-round bot fight with Overclock ready. Quick Spar can also run with the judge offline.

Install Git, Node.js 20 or newer, [Roblox Studio](https://create.roblox.com/docs/studio/setup), and the [Rojo 7 CLI](https://rojo.space/docs/v7/getting-started/installation/#installing-the-server).

1. Clone the repo and start the judge. Leave this terminal open.

   ```sh
   git clone https://github.com/leminh-lockin/noob-vs-senior-programmer.git
   cd noob-vs-senior-programmer/judge
   npm ci
   npm start
   ```

2. Open a second terminal in the repository root and build the place.

   ```sh
   rojo build --output code-duel.rbxl
   ```

3. Open `code-duel.rbxl`. In Studio, select **Server & Clients**, set the count to **2**, and press Play. Click **PvP Duel** in both player windows. For a solo duel, start a single client and choose **Rookie Bot**, **Rival Bot**, or **Expert Bot**. Choose **Solo Practice** to work on code without combat. If using a different place, enable **Allow HTTP Requests** in its security settings. [Studio multiplayer testing](https://create.roblox.com/docs/studio/testing-modes)
4. Write code in the editor, select **Run Samples**, and then **Submit**. The editor has line numbers, highlighting, and auto-indent. On smaller screens, use the **Problem / Code** tab to switch panels.

| Action | Keyboard |
| --- | --- |
| Quick Strike | F |
| Heavy Breaker | R |
| Dash | E |
| Block | G |
| Weapon skill | T |
| Overclock | Q |

The on-screen buttons also work. Attacks have distinct windups, light strikes alternate arms, and fighters lean, recoil, and fall on a knockout. Use the standard Roblox drag and zoom controls in every mode. The FX switch reduces screen flashes. The Music switch mutes the background tracks separately from combat sounds.

Lobby music is [Games with 8 Bit Hip Hop](https://create.roblox.com/store/asset/9048373263) by Jim Condelli. Combat music is [Chiptune](https://create.roblox.com/store/asset/1841610162) from KPM Main Series. Both tracks are from the Roblox Creator Store.

The cabinet textures are embedded in the game source, so the Rojo build needs no separate art files. Some cabinet artwork was generated with ComfyUI and Stable Diffusion 1.5.

## Example

For **Neon Checksum**, input `5` followed by `4 -3 6 5 8` produces `18`.

```python
n = int(input())
values = list(map(int, input().split()))
print(sum(value for value in values if value % 2 == 0))
```

**Run Samples** returns **Samples passed**. **Submit** checks the remaining cases and returns **Accepted**. The earliest accepted submission unlocks **Overclock**.

## Tech Stack and Storage

Roblox Studio and Luau run the editor, arena, and match server. Rojo builds the Studio place from the source tree. The local Node.js judge runs Python through Pyodide in timed workers. It supports common contest syntax and built-ins. Imports, private attributes, and file or network APIs are unavailable to submissions. Test cases live in the judge, and match and practice data live in temporary server memory. XP, coins, and career stats use Roblox DataStore in published experiences and remain temporary in Studio.

The judge binds to localhost for Studio playtests. A Roblox cloud deployment requires a separately hosted judge with server authentication, stronger process isolation, and private ranked test data.

## Roadmap

- [x] Replace the quiz with a Python editor, samples, and judged submissions
- [x] Award Overclock by earliest accepted submission time
- [x] Add best-of-three combat, block, dash, and rematch
- [x] Schedule feature: add Stack Yard and rotate the arena each duel
- [x] Add solo practice and three Compiler bot difficulties
- [x] Award weapons and signature moves by solve time
- [x] Ship Factory Cartridge art, local textures, and responsive controls
- [ ] Deploy an authenticated production judge
- [ ] Add more original problems, animation sets, and ranked play

## Demo

[Code Duel preview and downloads](https://github.com/leminh-lockin/noob-vs-senior-programmer/releases/tag/v0.4.0-preview).
