# Vehicle Item Unlock

An [Openplanet](https://openplanet.dev) plugin for ManiaPlanet 4, which lets ghosts, replays, and maps use vehicle items from any environment in every title.

Normally, a title only lists items from environments it has. A car saved in Canyon works in TMStadium game modes, but replays with it fail to open ("You don't have the model '...'"), and ghosts show up as the default car of the map.

## Features

- Loads the car from its item file, no matter how it's named or which environment it was saved in.
- Doesn't touch cars that the game already finds.

## Usage notes

- The item file has to be **in the same place** as in the title pack. For `Vehicles\LagoonCar.Item.Gbx`, that's `Items\Vehicles\LagoonCar.Item.Gbx` in your user folder. Without the file, the car still can't be used.
- Up to 64 different item files can be opened. To open more, turn the plugin off and on again.
- To drive stocked vehicles other than the StadiumCar (not its item variants) on Stadium maps, you still need the Stadium Unlock plugin.
