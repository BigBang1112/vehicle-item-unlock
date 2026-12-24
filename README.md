# Vehicle Item Unlock

An [Openplanet](https://openplanet.dev) plugin for ManiaPlanet 4, which lets ghosts, replays, and maps use vehicle items from any environment in every title. It also makes the `Profile` skin work for vehicle items in gamemodes.

Normally, a title only lists items from environments it has. A car saved in Canyon works in TMStadium game modes, but replays with it fail to open ("You don't have the model '...'"), and ghosts show up as the default car of the map.

## Features

- Loads the car from its item file, no matter how it's named or which environment it was saved in.
- Doesn't touch cars that the game already finds.
- Shows the skin you picked in your profile when a gamemode asks for it.

## Profile skins

```
ItemList_AddWithSkin("Vehicles/CanyonCar.Item.Gbx", "Profile");
```

This should show the skin you picked for CanyonCar in your profile. Normally, you get the default skin, the same as with `ItemList_Add`.

The game keeps your skins under the stock vehicles, but looks for one saved under the exact item. The plugin looks for the skin of the stock vehicle that the item is made from.

- Vehicles added with `ItemList_Add` or with a specific skin stay the same.
- If you never picked a skin for the stock vehicle, the item keeps its own default skin.
- The skin follows the stock vehicle, no matter how the item is named or what it looks like. Avoid `Profile` for items with a custom model that doesn't fit skins of that vehicle.
- Online, **skins of other players can still be missing**. The game only sends skins for the vehicles of the title and the map.

## Usage notes

- The item file has to be **in the same place** as in the title pack. For `Vehicles\LagoonCar.Item.Gbx`, that's `Items\Vehicles\LagoonCar.Item.Gbx` in your user folder. Without the file, the car still can't be used.
- Up to 64 different item files can be opened. To open more, turn the plugin off and on again.
- To drive stock vehicles other than the StadiumCar (not its item variants) on Stadium maps, you still need the Stadium Unlock plugin.
