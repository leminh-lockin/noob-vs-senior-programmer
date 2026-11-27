# Noob vs Senior Programmer

A Roblox 1v1 fighting game where answering programming questions unlocks special attacks.

## The Problem

Practicing algorithms alone can get repetitive. Short quiz rounds give two friends a reason to work through a question, then let them use the answer to get an advantage in a fight.

## How It Works

Two players start with 100 HP. Each player has 10 seconds to choose Easy or Medium, with Easy selected by default. The server draws an unused question for each player. They have up to 25 seconds to answer before combat starts. A correct Easy answer earns **Double Slap**. A correct Medium answer earns **Divide by Two**.

Combat lasts up to 45 seconds. Move within range and press **F** for a basic Slap or **Q** for the earned special. The on-screen buttons work too. A special is spent when it lands, and an unused special expires at the end of the round. HP carries into the next round. A knockout or departure ends the match early. After five rounds the player with more HP wins, and equal HP is a draw. The next match starts automatically and uses the other arena.

![System diagram showing both HUDs, the match controller, the question bank, and combat](system-diagram.svg)

The server validates actions against the current round and timer. Both clients see the current HP and outcome, while each sees only their own question and skill.

## Tech Stack and Storage

| Area | Choice |
| --- | --- |
| game and scripting | Roblox Studio and Luau |
| local build | Rojo 7 |
| networking | Roblox RemoteEvent |
| questions | Server-only `QuestionBank` ModuleScript |
| HP, unlocks, and match progress | Temporary server memory |
| external services and database | None |

## Run in Roblox Studio

Install [Git](https://git-scm.com/downloads), [Roblox Studio](https://create.roblox.com/docs/studio/setup), and the [Rojo 7 CLI](https://rojo.space/docs/v7/getting-started/installation/#installing-the-server). Sign in to Studio and put the Rojo executable on your PATH.

1. Clone and build from a terminal.

   ```sh
   git clone https://github.com/leminh-lockin/noob-vs-senior-programmer.git
   cd noob-vs-senior-programmer
   rojo build --output build.rbxl
   ```

2. Open `build.rbxl` with **File > Open from File** in Studio.
3. In the Studio test controls, choose **Server & Clients**, set the player count to **2**, and press Play. Use the two client windows to play. The server window shows the simulation. [Roblox Studio testing modes](https://create.roblox.com/docs/studio/testing-modes)
4. Both clients can choose and answer independently. Move with the normal Roblox controls and use the attack buttons or **F** and **Q**.

### Example Round

- **Input** Both players pick a difficulty. One player picks Easy and sees "A loop visits each of n array elements exactly once. Its time complexity is:". They select **O(n)**.
- **Output** The combat HUD offers **Double Slap**. If that player moves within range and presses **Q**, a clear hit deals 15 damage, bringing a full-health opponent from 100 HP to 85 HP. The special button then shows **No special available**.

### Changes From the Plan

The MVP keeps both difficulty tiers and both planned specials. Difficulty selection gets its own short timer, and a new match starts automatically after the result screen. Stack Yard is the first map added from the Schedule quadrant.

## Roadmap

- [x] Build the Debug Pit arena with separate fighter spawns
- [x] Draw random Easy and Medium questions and validate answers on the server
- [x] Unlock Double Slap and Divide by Two
- [x] Add HP, basic damage, round timers, and match results
- [x] Add Stack Yard with cover and alternate maps between matches
- [ ] Add hard questions and ultimate attacks
- [ ] Add Edge Case Grenades

## Demo

[Download the Studio place and demo files](https://github.com/leminh-lockin/noob-vs-senior-programmer/releases/tag/v0.1.0).
