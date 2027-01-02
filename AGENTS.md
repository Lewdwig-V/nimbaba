# Working on Nimbaba

A wordless, deterministic puzzle game in Lua and [LÖVE](https://love2d.org) 11.5. It also runs in the browser through love.js. `DESIGN.md` explains the rules and the thinking; read it before changing how anything plays or looks.

## Commands

On Windows use `lovec` instead of `love`, or nothing is printed.

| To | Run |
|---|---|
| Play | `love .`; F11 or Alt+Enter fills the screen, and is remembered |
| Test | `love . test` prints `ok`, or what failed |
| Try one room, or several in a row, without touching the save | `love . path/to/room.lua` |
| See the cutscenes | `love . memories`; any key but M goes on to the next |
| Test knocking | `love . levels/knocking/1.lua levels/knocking/2.lua levels/knocking/3.lua`; it prints how many knocks each room took |
| Find new rooms without loops | `node tools/search.mjs <folder>`; the options are at the top of the file |
| Find rooms with loops | `tools/loops/find.rs`, then `tools/loops/rooms.py` to rank them with simulated players and untangle their lines; how is at the top of each |
| Find rooms with sliders, and rank or solve any room | `tools/sliders/find.rs`, with sliders, loops or both; how is at the top |
| Find rooms bigger than the screen | `tools/sliders/find.rs`, with the kinds that start with `join`; how is at the top. `tools/big/find.rs` made the small ones they are joined from |
| Play the candidates for World 4 | In PowerShell, `lovec . (Get-ChildItem levels/fourth/*.lua).FullName`: 1 to 15 in order, then two more bosses and four secrets |
| Test the rough rooms with wheels | `love . levels/wheels/1.lua levels/wheels/2.lua levels/wheels/3.lua` |
| Play World 5 without its boss | In PowerShell, `lovec . (Select-String 'levels\.(\w+)' levels/fifth.lua).Matches.ForEach{ "levels/$($_.Groups[1].Value).lua" }` |
| Find rooms with wheels, and rank or solve any | `tools/wheels/find.rs`; how is at the top |
| Try the switchboard with five worlds | `love . switchboard`; R goes back to it from any room |
| Test the rough big rooms | `love . levels/bigger/1.lua levels/bigger/2.lua`, and so on up to 7. The first three are the trial |
| Build the web version from the last commit | `sh web/build.sh <folder>`; it downloads the engine |

Run the test after every change.

## Where things are

| File | Holds |
|---|---|
| `graph.lua` | The rules, with no drawing or state |
| `main.lua` | Input, drawing, the win sequence, saving |
| `sound.lua` | Every sound, synthesized at startup, and all volumes |
| `save.lua` | The save's format |
| `memory.lua` | The cutscenes after every fifth room: what they say, and when |
| `touch.lua` | Where the buttons and the game go in the window |
| `levels/` | One file per room; `paint` is a painting that says how to find a secret room, on a wall or on the `floor` of a slot; `init.lua` sets the order, `second.lua` the second world's and `third.lua` the third's. `fifth.lua` has World 5's, which aren't in the game yet. `overworld.lua` is the room between them, in parts that appear as worlds open, and `switchboard.lua` the way back to any room, which World 5 turns into `worldwheel.lua`. `fourth/` has the candidates for World 4, and `bigger/` the rough rooms before them. `wheels/` has the rough rooms for World 5, on triangles: `six` makes them, and `eyes` are grey arrows that see whatever comes past. `knocking/` has the rough rooms for the Puzzle of the Day; `knock` makes the runes wait, and `scratches` is the tile of its count |
| `test.lua` | Every room's only solution and how far away it is, plus saves and sounds |
| `web/` | The browser page and its build script |

## Rules

- **No words in the game.** No hints, labels or numerals either; tally marks give the room's number, and in one painting a number of laps. The only letters are on keycaps in the controls box, and in the invented script.
- **Every room has exactly one solution.** Loops of arrows belong to the second world and later ones; the test refuses them in the first. There the order of the turns matters too, but only one setting may open the room.
- **Sound only repeats what the board shows.** The game must work muted, and sounds that overlap must sum to under 1.
- **Draw in the game's own style:** a 320 by 200 canvas scaled by whole numbers (in the browser and on touch screens, to fill the space), shapes made with `stroke`, colors from the list at the top of `main.lua`, where `LOOK` has what differs by world. Corner brackets mean an altar, and nothing else.
- **Pixels are not proof.** Look at a screenshot after changing how something is drawn.
- Keep changes small, and comments short: say why, not what. A known limit gets a comment starting `shortcut:`.
- `README.md` is cryptic on purpose. Leave the explaining, and the secrets, to `DESIGN.md` and this file.
- **Plans go in `DESIGN.md`,** secrets included, not in files that git ignores.

## Adding a room

1. Answer the questions under "Checking a Room" in `DESIGN.md`.
2. Add the file to `levels/`, with `shapes` for what the runes of any loop show at the start (`shapes` also makes ripples wait for the player, as in every room of the second world; there, use `{}` if there is no loop), and with a `name` of letters and spaces, 20 characters at most. If the bottom left is taken, `sign` moves the name and tally, in pixels.
3. Add it to `levels/init.lua`, `levels/second.lua`, `levels/third.lua` or `levels/fifth.lua`, and to `test.lua`. If it is in the order, add it to the table in `DESIGN.md`.
4. Play it through, by hand or with real clicks.

Saves hold a room's name, so renaming a room sends players who had reached it back to the first. Renaming the last room also forgets that players beat it. If a room has to go, map its name in `save.lua`, as for The Real Test.

## Traps

- **Reading a file that isn't there freezes the browser version.** Ask `love.filesystem.getInfo` first.
- **Replace the saves, never remove them.** Another open tab would put a removed file back. There are four: `save`, `second` and `third`, one for each world, and `world`, the one last played and the altars that the player has been shown.
- **The browser only stores saves when told to.** `web/index.html` does that every two seconds.
- **Browser sound stays off until the first key, click or tap.** iPhones only allow it as a touch ends, which `web/index.html` handles.
- **A touch also arrives as a mouse press.** The mouse callbacks ignore those, by `istouch`.
- **An error opens a window and waits.** Give scripted runs a time limit.
- **Scripted runs use the real save.** Work in a copy with a different `t.identity` in `conf.lua`.
