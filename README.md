![Character Editor](media/banner.png)

# Character Editor for FasterMP

Freemode-style character creator: face, hair, clothing, tattoos and body shape on a live preview, in 13 languages, for mouse,
keyboard and controller. Made for FasterMP build 214.

![Face](media/2-face.jpg)

## Install
1. Download the latest ZIP under **Releases** and copy the folder `character-editor` into the `resources` folder of your server.
2. In the server console, enter `refresh`, then `start character-editor`.
3. In game, type `/character` in the chat.

Players install nothing.

## What players can do
| | |
|---|---|
| ![Hairstyle](media/3-hair.jpg) | ![Clothing](media/4-clothing.jpg) |
| ![Character](media/1-character.jpg) | ![Body](media/5-body.jpg) |
| ![Extras](media/8-extras.jpg) | ![Tattoos](media/9-tattoos.jpg) |

- **Character:** man, woman or one of 1011 other characters, with search.
- **Head:** face, skin tone, hairstyle, hair color, beard, make-up.
- **Clothing and extras:** full outfits or single pieces, hats, glasses, jewelry, tattoos.
- **Body:** build presets, height and 26 sliders.
- **Looks:** 6 save slots on the player's own PC, plus undo, random and light. "Done" saves the character on the server.

The editor opens in the language the game was started with. Players can pick another one with "Language" in the bar at the bottom.

## Settings
Everything is in `shared/config.luau`. After a change: `restart character-editor`.

| Setting | Meaning |
|---|---|
| `command` | chat command, default `character` |
| `language` | `"auto"` or a fixed language such as `"en"` |
| `open_on_first_join` | new players see the editor right away |
| `location` | `false`: the editor opens where the player stands. Or a fixed place: `{ x = 120.5, y = -340.2, z = 31.0, heading = 90 }` |
| `location_return` | `true`: after the editor closes, the player goes back to where they were. `false`: they stay at the fixed place |
| `restore_on_join` | put the saved character back on after joining and after death |
| `restore_delay_ms` | raise it if another resource (such as `save`) resets the character |
| `slots` | number of save slots |
| `lights`, `start_light` | light moods in the editor |
| `preview_height`, `camera_side` | move the preview |
| `CE_STYLES` | the street styles people and outfits come from |

Allowed characters are in `shared/models.luau`; delete a line to block one.

Fixed place: go there as an admin, look where the character should look, and type `/characterspot`. The server console shows the
finished `location = ...` line. Choose an open spot with about 5 meters of free space in front. Everyone uses the same spot, so
players who edit at the same time stand inside each other.

Admin command: `/resetpeople man` or `/resetpeople woman` reads new random people (faces and outfits) for men or women from the
game. The supplied photos only fit the supplied people, so new faces show their skin tone instead of a photo.

## Good to know
- FasterMP allows one character change every 8 seconds, so "Done" can take a moment.
- Not every mix fits. If the game refuses one, the editor goes back to the last look.
- Some thick tops do not fit under some jackets. The editor then swaps the top or takes off the jacket.
- For tattoos and body shape the character takes off its top. The saved look stays the same.
- Saved characters are in `store.json`, which the server creates in this folder. Keep it when updating, and never pass it on.

## License and sources
GPL-3.0, see `LICENSE`. You may use, change and pass on the editor under the same license, with source code and these credits:
- Clothing catalog and names in several languages: Suspect / Bogdy Menu (GPL-3.0)
- Measured skin colors and Korean names: Modmee Character Editor (GPL-3.0)

Unofficial fan project, not affiliated with Rockstar Games or Take-Two. The tile photos show content from the game, which
belongs to its owners.
