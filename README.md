# Cloud Snatchers

A Roblox game about floating sky islands, cute cloud creatures called **Puffs**, and snatching them from other players.

## How to play

- Up to 12 players, each with their own sky island with 10 pads for Puffs.
- Puffs earn coins every second. Rarer Puffs earn more.
- Hatch eggs on your island to get new Puffs: Cloud Egg (50), Sky Egg (750), Star Egg (8000).
- Walk across the bridges to other islands, hold **E** on a Puff to snatch it, and run home. You're slower while carrying it.
- Everyone has a **Bonk Bat**. Bonk a thief and they drop the Puff, which flies back home. Bonk them off the edge for extra fun.
- Press the **Lock** button on your island for a 30 second shield that stops snatching (60 second recharge).
- Hold **F** on your own Puff to sell it for coins.
- **Shop** button: buy Speed and Bonk Power upgrades.
- **Puff Index** button: see which Puffs you've found from each egg. Find them all to claim a coin reward.
- **Eggs** button: see the odds for every egg.
- **Day and night**: every 4 minutes night falls for 2 minutes. At night Puffs earn **2x coins** and the **Moon Egg** in the middle hub wakes up.
- **Worlds**: Ember Clouds (25K), Frost Clouds (600K), Candy Clouds (15M), Cosmic Clouds (400M), Storm Clouds (12B) and Rainbow Clouds (500B). Unlock a gate to hatch that world's two eggs.
- **Golden Puff**: every 3 minutes a Golden Puff falls into the arena in the middle. Hold **E** to grab it and carry it to your island to win a random Legendary, Mythic, Secret, Divine or Celestial Puff. Everyone else will try to bonk it off you, and when they do it drops right there for anyone to grab.

There are **80 Puffs** in 16 eggs across 7 places (your island, the night-only Moon Egg, and 6 worlds: Ember, Frost, Candy, Cosmic, Storm and Rainbow Clouds). Every Puff has its own look: ears, horns, wings, crowns, halos, flames and more. The full list is in `src/shared/Config.luau`.

Hold **Shift** to run (phones get a Run button).

## Open it in Roblox Studio (easy way)

1. Download `CloudSnatchers.rbxlx` from this repository.
2. Double-click it, or in Roblox Studio use **File > Open from File**.
3. In **Game Settings > Places**, set max players to 12 (one per island).
4. Press **Play** to test. To test stealing, use **Test > Clients and Servers** with 2 players.

The whole world is built by scripts when the game starts, so the place looks empty in edit mode. That's normal.

The Puffs' cloud body and the island pieces (grass top, floating rock, trees, bushes, boulders) are 3D models made in Blender. They live in **ReplicatedStorage > PuffMeshes** and **ReplicatedStorage > WorldMeshes** inside the saved place. If they're missing (for example in a fresh `CloudSnatchers.rbxlx`), the game uses its older look made of simple parts.



**Rarity:** Common, Uncommon, Rare, Epic, Legendary, Mythic, Secret, Divine, Celestial. Epic and up glow, Legendary and up have sparkles circling them and a big hatch show, Mythic shifts through rainbow colors, Secret shimmers in purple smoke, Divine shines with rising light, Celestial is rainbow with falling stars.

### Saving progress

Saving uses DataStores. It only works after you publish the game (**File > Publish to Roblox**) and turn on **Game Settings > Security > Enable Studio Access to API Services**. Until then the game works but shows "Progress won't save".

## Changing the game

All the numbers (prices, Puff incomes, egg odds, speeds, shield time) are in `src/shared/Config.luau`. Change them there.

After editing files in `src/`, rebuild the place file:

```
python3 tools/build_place.py
```

If you use [Rojo](https://rojo.space), `default.project.json` maps the same folders and you can sync live into Studio instead.

## Code layout

| File | What it does |
| --- | --- |
| `src/shared/Config.luau` | All game settings |
| `src/server/Main.server.luau` | Starts everything, handles players joining and leaving |
| `src/server/Services/WorldService.luau` | Builds the hub, islands, bridges and sky |
| `src/server/Services/PuffService.luau` | Puff models, hatching, selling, coins per second |
| `src/server/Services/StealService.luau` | Snatching, carrying, the island shield |
| `src/server/Services/BonkService.luau` | The Bonk Bat |
| `src/server/Services/DataService.luau` | Saving and loading |
| `src/server/Services/ProgressService.luau` | Shop upgrades and the Puff Index |
| `src/server/Services/GoldenService.luau` | The Golden Puff event in the middle |
| `src/client/Hud.luau` | Coins and speed display, Shop, Index and Eggs windows |
| `src/client/Client.client.luau` | Pop-up messages, which prompts you see, Puff bobbing |

The server checks every action (snatching, hatching, selling, bonking), so cheaters can't steal from far away or spawn coins.
