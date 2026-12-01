# Cloud Snatchers

A Roblox game about floating sky islands, cute cloud creatures called **Puffs**, and snatching them from other players.

## How to play

- Every player gets their own sky island with 10 pads for Puffs.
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
- **Ember Clouds**: a volcanic world past the islands. Unlock its gate for 25K coins to hatch the Ember Egg.

| Puff | Rarity | Coins per second |
| --- | --- | --- |
| Fluff Puff | Common | 1 |
| Sunny Puff | Uncommon | 4 |
| Bubble Puff | Rare | 12 |
| Storm Puff | Epic | 35 |
| Rainbow Puff | Legendary | 100 |
| Golden Puff | Mythic | 300 |
| Moon Puff (night) | Epic | 60 |
| Comet Puff (night) | Legendary | 200 |
| Nebula Puff (night) | Mythic | 700 |
| Ash Puff (Ember) | Rare | 25 |
| Magma Puff (Ember) | Epic | 80 |
| Blaze Puff (Ember) | Legendary | 250 |
| Inferno Puff (Ember) | Mythic | 900 |

## Open it in Roblox Studio (easy way)

1. Download `CloudSnatchers.rbxlx` from this repository.
2. Double-click it, or in Roblox Studio use **File > Open from File**.
3. Press **Play** to test. To test stealing, use **Test > Clients and Servers** with 2 players.

The whole world is built by scripts when the game starts, so the place looks empty in edit mode. That's normal.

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
| `src/client/Hud.luau` | Coins and speed display, Shop, Index and Eggs windows |
| `src/client/Client.client.luau` | Pop-up messages, which prompts you see, Puff bobbing |

The server checks every action (snatching, hatching, selling, bonking), so cheaters can't steal from far away or spawn coins.
