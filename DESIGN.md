# Nimbaba - deterministic, turn-based puzzle game with the **Babacore** aesthetic

Here is a concrete blueprint for the game's visual language, core mechanics, progression architecture, and a worked puzzle sketch.

**This document has spoilers,** the secrets and the endings included. Section 7 has the biggest.

---

### Guiding Principle: No Text, Discovered Rules

The game never explains itself in words. It should feel a little cryptic at first, and players work out the rules by experimenting. We guide them gently, through **progressive disclosure**:

* **No words, ever:** no tutorials, hints, labels or numerals. If a room needs a caption, redesign the room. The one exception is a small box of control glyphs (keycaps such as Q and E, and mouse buttons) shown briefly in the very first room, and anywhere when the player presses a key that does nothing. It has letters on keys, but no words. Buttons with the same glyphs sit in the margins, for fingers and mice, dim until a mouse points at them. Touch screens have only those, with one more to choose which way a tap turns.
* **Names nobody can read:** each room shows its name in Nimbaba, an invented script: large as it opens, then small in a corner, for anyone who wants to work on it. It is a real cipher, never explained: every letter always looks the same, and its strokes add up to its number in the alphabet, just as runes are built from layers. A name can be a hint for anyone who cracks it. The way in is the first thing the game shows: the word "Nimbaba", which is the game's name and the script's, written in itself.
* **A number anyone can read:** tally marks beside the name count the rooms, so that players can say where they are. Secret rooms have none, and leave no gap in the count.
* **Cryptic, not opaque:** players may not know *why* something happened, but they should always see *that* it happened. Every action that changes a rune shows the change, and a win is unmistakable.
* **Hard is fine, mean has to be asked for:**
  * **Rooms on the way may be hard, but never mean.** They don't set out to humiliate, and they don't spring a scary new thing on players without an easy meeting first. A player who panics has stopped thinking.
  * **Secret rooms should be mean.** Devious, diabolical, bait on every altar: it is encouraged. But players must have asked for it, by pressing a mysterious button or by some other plainly unwise act that invites disaster. Nobody may end up in one by just playing on, and they can always leave.
  * **Every room is fair, the mean ones too.** One solution, no guessing, and only rules that players have met. The cruelty is in what players assume, never in what the game hides.
* **One new idea per room:** each room starts from something familiar and adds a single unknown.
* **How a rune is made can be looked up** *(a trial)*. A button, or the ? key, opens a panel with one grey example that holds every rune the player has met, each looking at all the smaller ones, as in Knock. A new rune joins the same graph. They stand on a pentagon, so the square completes a pentagram, which we should pretend was planned. Past the square they stand on a circle: a hexagon after World 4, and all nine, with 36 arrows, after World 5. It was a row of recipes first, one for each rune, but that was a tutorial: players are meant to take the graph apart themselves. It never says what happens when a smaller rune is missing, which Hollow teaches. Its glyph is a rune looking at two others, as a question mark would promise help.
* **Wrong answers teach:** a failed setting should show something true about the rules. Experimenting is free, with unlimited undo and no fail state.
* **Never advance on its own:** a solved room stays until the player chooses to leave, however long that takes. Working out what they did right is part of the puzzle.
* **The way on is in the room:** no button, banner or prompt. An altar's open door shows more doorways, one beyond another, and going through it leads on. The altar is pointed at as it opens, which lights what feeds it and fades what cancelled.
* **A solved room is still alive:** the door is open for as long as the altar is empty. Everything still works, so players can undo and redo to retrace how they got there, in both directions. Any change shuts the door, and putting it right opens it again.
* **Solved means at ease:** the runes that can change hop on a lazy beat, neighbors in turn, and the wobble keeps time with them. The runes that can never change still hold still, because that means something.
* **Starting over takes intent:** holding Esc for five seconds erases the save and restarts the game. The controls show a key that keeps filling beside a bomb with a lit fuse, and one of the buttons has the bomb. A filling pie shows that it is a hold, so no words are needed, and letting go early changes nothing.
* **Hint by example:** locked graphs show finished, working examples to study. They never point at the answer.
* **Rooms are the only gate:** nothing is announced as learned or unlocked. Players who already understand can walk past the early rooms.

---

### 1. The Babacore Visual Language (Zero Numbers)

Chunky, high-contrast, slightly wobbling 2–3 frame pixel-art glyphs on a black or nearly black background—fits a deterministic nimber puzzle like a glove. 
Think *Baba Is You* meets *The Witness*: zero tutorial text, pure visual deduction, and a world map that lets veterans walk straight past the early gates if they already deduce the algebra.

Players never see `0, 1, 2, 3, 4` or `XOR`. Instead, every nimber is a **composite geometric rune** made of overlapping concentric rings/pips representing powers of two:

* **$*0$ (Null / Empty):** A faint, hollow dotted circle. Completely inert; represents a dead end or a solved $\mathcal{P}$-position.
* **$*1$ (The Spark):** A tiny solid central dot.
* **$*2$ (The Bar):** A crisp horizontal diamond or twin vertical ticks surrounding the center.
* **$*4$ (The Frame):** A bold outer square outline.
* **$*8$ (The Crown):** Four corner chevrons outside the square.

**Why this makes nim-addition ($\oplus$) effortless:**
Any nimber from $*0$ to $*15$ is literally just the **visual superposition** of those four glyphs inside one tile (e.g., $*5$ is a square with a central dot; $*6$ is a square with a diamond).

* When two runes combine via **nim-addition ($\oplus$)**, you simply overlay them: any matching glyph layer flashes white and **annihilates**, while non-matching layers remain. Players learn $5 \oplus 3 = 6$ visually before they ever translate it to binary.

---

### 2. Core Grid & Graph Mechanics

Every level is a deterministic, turn-based puzzle on a square grid populated by **Nodes** connected by **Directed Bridges** (one-way energy conduits), plus a player-controlled **Cursor** (or little pixel avatar) that can toggle, rotate, or place a limited inventory of tiles.

#### A. The $\text{mex}$ Rule (Graph Evaluation)

Every node automatically computes its own rune based on the nodes its outgoing bridges point to:

* A node with **no outgoing bridges** (a sink) defaults to **$*0$** (hollow circle).
* A node pointing *only* to $*0$ becomes **$*1$** (dot).
* A node pointing to $*0$ and $*1$ becomes **$*2$** (diamond).
* In general, a node displays the **smallest glyph combination missing** from its immediate downstream neighbors ($\text{mex}$).

If you rotate a bridge or block a path with a wall tile, the change ripples backward across the graph in a crisp, rhythmic domino animation (`tick-tick-tick`), updating every upstream node's rune.

#### B. Disjunctive Sum Gates ($\oplus$ / Bridge Relays)

When multiple independent sub-graphs feed into a **Collector Altar** (the level's exit lock), the Altar doesn't take the $\text{mex}$—it takes the **nim-sum ($\oplus$)** of all incoming runes, visually overlaying their glyph layers on the door.

* **Win Condition:** Every Collector Altar in the room must be reduced to **$*0$** (all glyph layers cancelled out into a hollow circle) simultaneously, or match the exact target rune etched into the exit gate.

#### C. Pointing at Things

Pointing at a rune or an altar shows how the board fits together. It may show **structure**, but it never does the player's thinking.

| Pointing at | Shows |
|---|---|
| A rune or an altar | The arrows it is worked out from, in white |
| A rune | The arrows that point at it, from the runes and altars that rely on it, in a paler tint of their own color |
| An altar | The layers that cancel, faded in the runes that feed it. Whatever keeps its color is what is left over |

**One question at a time.** A rune answers "what do I rely on, and what relies on me?" An altar answers "what cancels?" The two views never mix:

* Only one thing is pointed at, and it is either a rune or an altar, so only one view is ever on.
* Each view has its own means. Runes change only the color of arrows. Altars light their own arrows, and are the only thing that fades layers.
* Within a rune's view, white always means "I rely on this" and the paler tint always means "this relies on me". No arrow can be both. A ripple is the one exception: the arrows it follows turn white for a moment, wherever the player points.

Anything added later has to fit one of these views or replace it, not draw over it.

**Loose arrows.** An arrow that hits nothing isn't counted at all, which is not the same as pointing at a $*0$. So it is a stub with no head, and it stays orange when its rune is pointed at. Drawn as a short arrow, it had its own designer thinking it pointed at a $*0$. That it can be *useful* is still for Breather to teach.

A short stub means that nothing is there and nothing can be. Where a slot crosses its way, dots lead on from the stub to the last stop in line, because a rune could slide into view there. There is still no head, since nothing counts yet. Watch for players who take the dots for a $*0$, which is a dotted ring.

**Fixed runes.** Some runes can never change, because they own no pivot and neither does anything they lead to.

* **Seen:** if it wobbles, it can change. Fixed runes and grey arrows hold still. Every other rune wobbles, and so do orange arrows, altars and the gold arrows that belong to them.
* **Heard, when pointed at:** their sound is short and dry. A rune that can change bounces a few times, quieter and quicker, like something still loose. The bounces stay apart, because an echo fast enough to blur becomes a silly twang.
* **No hint:** it depends only on how the room is built, never on how the pivots are set. A rune that *could* change but happens not to still wobbles and bounces.

**A ripple shows its path.** Changes travel rune by rune, with a tick each, but the next rune can be across the room. So before each step, the arrows it follows turn white, from the rune about to change to those that just did, and they stay lit as long as its flash.

* **White still means "I rely on this",** as when pointing. It only shows what has already changed, never what a turn would do.
* **In a room with loops, a ripple waits.** Nothing changes until the player takes the next step: see The Second World.

**Decided against:**

* **Showing which layers a rune is missing:** working out the $\text{mex}$ rule *is* the puzzle.
* **Previewing a turn before making it:** undo is already free, so this would only make it cheaper to try everything. In a room with loops the pulses show which runes are next, but only once the turn is made, and never what they will become.

---

### 3. Progression & Non-Linear Hub (Welcoming Both Audiences)

To satisfy both casual spatial thinkers and seasoned combinatorial game theorists without boring either group:

* **The Hub Overworld (Like *Baba Is You* / *A Monster's Expedition*):** The overworld is itself a playable meta-graph. Solving levels illuminates bridges in the hub, computing nimbers on the map itself.
* **No Hard Tutorial Locks on Tier-3 Doors:** Early areas teach $*0 \to *1 \to *2$ through 3-tile micro-puzzles (30 seconds each). However, the **Tier-3 "Abyssal" Wing** is visible right off the starting hub, gated only by a **knowledge-check lock**—a compact puzzle that requires understanding $\text{mex}$ + $\oplus$ cancellation simultaneously. A newcomer won't know what the glyphs mean yet; a mathematician or hardcore puzzler can solve the lock in two minutes and dive straight into the brutal endgame puzzles.

**It is a room that is already solved,** with an altar for each world. It follows the rules like any other, so each altar is a worked example. A pair of dots feeds World 1's, a pair of diamonds World 2's, out of a loop at rest, and a pair of both World 3's. So the altars count the worlds. World 4's is a pair of squares, which Knock has to show first, and does, because World 4 can't open before World 1 is beaten. World 2 can, so none of its rooms may ever show one, and the test checks.

* **It grows,** because eleven ways out don't fit on one screen: five worlds, World Nimbaba, the switchboard, the Puzzle of the Day, New Game Plus and two endings. A new part only looks at older ones, so it never changes a rune that players have seen.
* **What isn't open isn't there.** A grey altar would give away how much is left, and the secrets with it. So no stretch of floor may wait empty for a place that hasn't opened, either. That goes for the switchboard's altar too.
* **An altar that opens is shown opening,** when the player next comes to the overworld. Pulses run along each new arrow from the runes that are there already, each new rune appears as they land, and the door opens last. Any press skips it. If the game closes first, it is shown next time.
* **World 3 is off the edge of the screen.** Following the pulse there is how players learn that there is more than they can see, where it costs nothing. World 4 then uses it against them. It takes a little of the surprise from World 4's first room, which is to be watched there.
* **World 4 is below World 3, and opens right after it.** Its power comes down from World 1's two rings, across a screen that holds nothing else yet but those two wires. It doesn't touch World 3's part, although the two open together, because an older save can have one without the other.
* **The view glides to keep the cursor in sight,** and can be dragged. A gold arrowhead at the edge points to each open altar out of view, and leads there. It was nearly all ten on one screen, in two rows, but that looked like a menu and had no room for another.
* **For testers:** in the overworld, or the very first room, undo undo redo redo undo redo undo redo mute mute opens every altar, by keys or by buttons. In the overworld it also plays all the memories. Undo and redo do nothing else there, unless the pivot of the first room has been turned.

**Tally marks** under a world's altar show the rooms beaten in it, with the one it leads to in white, so going back to an old room never looks like losing ground. A finished world stays at its last room, and the switchboard leads back to the others.

* **The game doesn't start here,** but in the first room. It did start here for a while, and a new player was shown a screen of things that meant nothing to them yet. Now the way here appears in the eighth room, Tug of War, along with World 2: the reset button becomes a globe whenever there is nothing to reset, and blinks for its first twenty seconds on show, as undo and forward do. It was six, with only the outline, and was nearly missed. Before that it only resets.
* **The first visit is the first cutscene.** World 1's altar, the switchboard's and then World 2's open on an empty floor. A player who never presses the globe sees all three when they beat World 1.
* **After that the game opens in the world last played.**
* **R leads there, once there is nothing left to reset.** So it is two presses away at most, and the picture changes from a rewind sign to a globe. The first press can be undone after coming back, because each world keeps its room as it was left.
* **In the overworld the button shows where it goes back to:** the rune from that world's altar, on that world's shade. A return arrow would look like undo.

#### The First World

Eight rooms introduce the rules. The rest add no new ones: they reinforce what players know, mildly subvert it, and slowly get harder. Players should come out of the first eight *thinking* they understand. The boss then shows them a rune they have never seen, made by the rule they already know.

| Room | Idea |
|---|---|
| 1. First Light | Turn a pivot; matching runes cancel. Three times: two mirrored, and one that wants a ring and not a dot |
| 2. Second Light | Ring and dot make a diamond. Twice as well |
| 3. Two Doors | The unfinished side can be the left one, and two altars can want different things: a dot, which is rings and nothing else, and a diamond. Two altars early, and easy, because the first player to meet them in Tug of War panicked |
| 4. Twin Echoes | All three make a diamond with a dot, and the diamond has to be made first. The first room that chance won't open: one altar, which stays shut until all four pivots are right |
| 5. Hollow | With no ring to point at, a rune is a ring itself, whatever else it points at. The altar wants nothing left, not the biggest rune. A short chain, before Relay's long one |
| 6. Relay | Build one rune to make another, through a longer chain |
| 7. Domino | One turn sets off a chain reaction. Just before World 2 opens, which is built on them |
| 8. Tug of War | Two altars share runes, so fixing one can break the other |
| 9. Breather | Aiming at nothing is useful: here it sets off a simple chain |
| 10. Loose End | The same in a longer chain. It came first, but playerbots found it three times as hard as Breather |
| 11. The Long Way Round | Aiming at nothing is now the tempting wrong answer: the ring has to come from pointing at a dot, as in Hollow |
| 12. Tangle | Crossing lines, with one rune feeding both parts of the answer |
| 13. Copycat | Two altars, and the solved example is now part of the puzzle: copying it never works |
| 14. Staircase | Three altars, needing a dot, a diamond and both. The runes built for the lower ones help to build the higher ones |
| 15. Knock | The boss: the first square |
| Whos There *(secret)* | Two altars with three runes going into each, one of them shared. Copying the examples can't work: at the top, a dot, a diamond and both have to cancel, which is what the layers always allowed and no room before it asks for |

**Beating Knock leads to the overworld, as the last room of every world does, but not quite the same game.** Its name has gained a K, and the controls have a key with that letter in the script and no picture. Room one has a mural of the runes in counting order, up to the square. The K key opens Whos There from any room of the first world, and goes back again. Beating Whos There lights the mural's square.

* **Why K:** in the first world no name has it before Knock's, so players who read the script have to know how its letters are built. Some names in the second world have it now.
* **Finding it by luck is fine.** Someone who presses every key will.
* **No faked crashes or broken saves.** They get reported as bugs, and a player has already missed a real win.

The boss used to be The Real Test, everything at once with seven pivots, and Knock was the secret. But its first player found that Knock felt like a boss and The Real Test didn't. A new rune is a bigger event than a bigger room.

#### The Five Worlds

The plan is five worlds of up to 15 rooms, three full bundles of tally marks each. The first four are built. 15 is a limit to aim under, not a number to fill. Beyond them is World Nimbaba, which has only secret rooms.

| World | What's new | Secret rooms | Opens |
|---|---|---|---|
| 1 | The rules | 1 (built: Whos There) | At the start |
| 2 | Arrows that circle back, and control over time | 2 (built: Are We There Yet, Well You Asked) | When World 1's eighth room is reached |
| 3 | Runes that slide and get in the way, and the square in an ordinary room | 3 (built: Dont Get Up, Budge Up, No I Insist) | When Worlds 1 and 2 are cleared |
| 4 | Rooms bigger than the screen, with diagonal and then eight-way pivots | 4 (built: Two Steps Back, Not That Way Either, No Good Deed, Borrowed Time) | When Worlds 1 and 2 are cleared |
| 5 | Wheels, and every rune up to the square with a diamond and a dot. Its boss is the first crown | None | When Worlds 3 and 4 are cleared |
| Nimbaba | The rules bend, in rooms of nine screens that use everything before them | 5, and nothing else | When all ten secret rooms of Worlds 1 to 4 are beaten, and World 5's eighth room is reached |

**World 2 opens halfway through World 1,** so that a player who is stuck has somewhere else to go. Seven rooms are beaten by then, which is half of them without the boss, and the last of those, Domino, has just shown them what a ripple is. Nobody gets past World 1 that way: Worlds 3 and 4 need it, as Knock has to show the first square, and so do both endings.

**After the first seven rooms, a stuck player nearly always has a second way on.** Nonlinear, but only a little: two or so ways, never an open map. Wherever a world opens the next thing halfway, that is on reaching its eighth room: seven beaten is half of it, without the boss.

| Where they are | The other way on |
|---|---|
| The rest of World 1 | World 2, and the other way round |
| World 2, with World 1 beaten | World 1's secret |
| World 3 | World 4, and the other way round |
| World 5 | The secrets left over and, from its eighth room, World Nimbaba |

Two gaps are left. A player who has beaten World 1's secret and is stuck in World 2 only has World 2's own. And one who has beaten all ten secrets has nowhere else to go in World 5's first seven rooms, so those must be gentle.

Clearing all five opens the ending. Section 7 has the secrets and the other ending.

**Each world has a look,** so players can tell at a glance where they are. It is made only of what has no meaning: the dark, the shade of grey, the room's sign and the marks on the floor. Runes, orange, gold and white are the same everywhere, so nothing has to be learned again. The marks hint at what the world is about, and mean that nobody has to rely on color.

| Rooms | Dark | Floor |
|---|---|---|
| World 1, and the overworld | Black | Dots |
| World 2 | Deep blue | Ripples |
| World 3 | Violet | Diagonal ticks |
| World 4 | Moss green | Stars with eight points |
| World 5 | Old bronze | Tiny wheels: a dot, and one each way an arrow can go |
| Secret rooms | Dried blood | Cracks, inside a mouth full of teeth |
| World Nimbaba *(planned)* | Dried blood | The same mouth, closing a little more in each room |

* **No dark but World 1's may look black,** least of all in the switchboard, where it is how players see which world they are pointing at.
* **Bronze is the closest a world gets to orange,** so its grey has less color in it than the rest of its look. What can't be used must never seem as if it can.
* **A secret room looks like a mistake to have entered,** whichever world it was found in. What leads there keeps its own world's look, so it gives nothing extra away.
* **The teeth never move.** Only what can change may do that. They also never touch the puzzle: each reaches only as far as the runes and arrows near it allow, whichever way the pivots point. Most of the mouth is in the space around the room, if the window has any.
* **World Nimbaba has to go further,** because by then players have seen this mouth at least seven times.

**The difficulty climbs in small steps.** The first world's got steep too soon, and needed two more rooms to smooth it. So a new idea comes in a small room of its own before the room where it bites. A bridge that gives away the next room's surprise is worse than the step it smooths.

A new rule need not carry a world alone. As a rough guide, a third of the rooms teach the new rule, a third turn an old habit into a mistake, and a third mix the two, up to a boss.

**The overworld is a machine that wakes up.** Clearing Worlds 1 and 2 sends power across the map, along its arrows, until it reaches the next two. It takes its time once, and never again (see section 3).

**The switchboard** is where a player goes back to a room, and sees how far they have come. It is a room and not a menu: nothing says what it is for, but every turn gives some of it away. An altar of its own in the overworld leads there. It opens right after World 1's, the first time that a player comes to the overworld.

* **Three pivots, and an altar that nothing feeds.** The first picks the world, and the whole room takes on its look. The others pick the room, one in fours and one by one, and the sign in the corner changes with them. No room is more than eight clicks away.
* **The altar is open if the player has reached that room.** If not, it is shut, and the sign gives the number without the name.
* **Scratches on the wall** stand for the world's rooms: bright if beaten, white for the one picked.
* **A rune in a small, round mouth** is how many of its secret rooms are not yet beaten, so an empty ring means none are left. The teeth are those of the secret rooms, and turn their red for a room where K leads to a secret that the player has found, beaten or not, so that it can be found again. In World 1 that is every room, once Knock is beaten. It was a row of teeth first, but nobody could read that, and runes are already the game's numbers.
* **That number looks like the number of the world** until a secret is beaten, as Worlds 1 to 4 have one to four. The four is a square, which Knock has shown by then. So on the next visit the old rune stays for a second, and then the player sees it drop. It also wobbles and sounds like any rune that can change.
* **It opens on the room the player came from.** Beating an old room again never loses the way to later ones.
* **To watch for:** whether a player who is told nothing works it out within a minute, and whether they notice the sign. All four ways of the first arrow are worlds now, so its rune is at a diagonal. Its pivot is off the second one's row, or the arrow would reach that one's runes while the fourth world is closed. A fifth world does not fit.
* **A world that isn't open isn't here either.** The first pivot's arrow has nothing to point at there, and the wall is bare.

**World 5 turns the switchboard into a wheel** (`lovec . switchboard` shows it). Its first pivot can't point to five worlds, but a wheel has six places, and with World Nimbaba there are six worlds.

* **It changes once the player has beaten World 5's first room,** not when its altar opens, or the switchboard would give wheels away before a room can introduce them. Until then the altar leads to the only room there is to go to.
* **The player sees it change, once.** The old one is there for two seconds, then the floor snaps to triangles and the wheel grows out of the first pivot. Without that, it could pass for a mistake.
* **Each rune on the rim is a world,** and a grey arrow looks at the one picked. A click brings the next, and no world is more than three away.
* **The gap is World Nimbaba's.** Until that opens, the arrow sees across it to the world on the other side, World 3, as it would on any wheel. So the gap says nothing, except to those who wonder why there is one.
* **The other two arrows count as the tally does:** one picks a bundle of five, the other the room in it. They used to count in fours, which never matched.
* **It stays a wheel,** because the save remembers it, as altar 99.
* **To settle:** how World Nimbaba looks here.

**Big rooms** need care, or they feel like work:

* **At most four screens,** two by two, and about 17,000 settings, which is five eight-way pivots. The test can try twice that in seconds, so the limit is what players can keep in their heads.
* **The view moves with the player,** who can also zoom out to see the whole room.
* **The rim points to altars out of view,** and shows whether each is empty. Never which arrow to turn.
* **Seen from far off, runes get simpler,** so that the whole web can be read at once. Those that can change still wobble, because that means something.
* **Small runes are repeated near where they're needed.** A square with a diamond and a dot looks at seven others. Built from only one of each, its room would have at least 18 crossings.

#### The Second World: Loops

Arrows can now circle back. There is no new rule. A rune is still what it cannot see, and a ripple still goes from a rune that changed to the ones that look at it. But now it can come back round to where it started.

* **A ripple may come to rest,** once a step changes nothing.
* **Or it may never.** Round some loops of three or five it goes for ever. That can't be waited out, only taken back.
* **A loop remembers.** The same arrows can rest in more than one way, so the order of the turns matters. The first world never does that.
* **Runes in the same step change together,** so there is no hidden order.

**The player controls time,** in every room of this world. The first world never does it. Later worlds may, one room at a time, to mix loops with their own rules or to turn an old habit into a mistake. In a room where the player controls time:

* **A turn only moves the arrow.** Then white pulses wait on the arrows of each rune about to change, straining towards it. They show which rune is next, but not what it will become. A white arrow still means only "I rely on this", so players can point at things while they wait.
* **Each step is watched, not just reported.** The pulses run up the arrows, from what a rune sees to the rune itself, and all land together. Only then does it change. Stepping back plays the same thing in reverse.
* **C steps back in time and V forward,** with a button each. That works after the ripple is over too, to watch it again. While a step is playing they do nothing. The buttons stay lit whenever there is a step to take, because dimming them on every press drew the eye away from the pulses.
* **Time is not undo.** Undo and redo are for changing your mind, so they take back a whole turn, as in the first world. The arrow that turned flashes with the runes that changed, all at once, and it sounds like a turn and not like a step. Each rune is the new one from the first moment, only white, with nothing left of the old one. Players go back and forth to compare what a loop remembers. Redo brings back the ripple where the player had got to.
* **Only those keys and buttons move time,** so a click to look at something never does.
* **One turn at a time.** No pivot turns until the ripple is over, so until then they are all grey and hold still, or the game would seem to have frozen. Trying to turn one shows the controls.
* **Orange is what you can use now.** During a ripple it moves from the pivots to the step buttons. Forward also blinks with the pulses until the first step is taken, and no longer: some ripples never end, and it must not urge players on for ever.
* **A trap shows the way out, once it has closed.** While a ripple goes round for ever no pivot can turn, so the only way on is to take the turn back. As soon as it returns to a board it has already shown, undo turns orange and blinks. Not before: until then the player hasn't seen that it never ends, and it must not give that away. In Cold Comfort that makes staying the plainly unwise act that a secret should ask for.
* **The altar answers last,** and the door opens only once everything is at rest.
* **The pulses are called time slugs.** A playtester named them. The game can't say so, as it has no words, but everyone who works on it should.
* **A waiting slug tugs,** twice a second, towards the rune it will change. Whatever can change jiggles and whatever can't holds still, so a pulse about to change something must look alive. It rests for a moment after each step, so that the flash is seen first.
* **Only the newest step is white.** Older flashes end when the next step lands, or a rune would still show what it used to be.

**Every new kind of loop gets a grey example first,** at rest, beside the one to solve, as in First Light.

| Room | Idea |
|---|---|
| 1. What Goes Around | The ripple comes back to the rune that began it, once, and stops. Twice, and the second time its ring has to be made first |
| 2. There and Back Again | A loop remembers. One pivot, turned away and back: every arrow is where it was, but not every rune. Twice, with one grey example between them for both altars, and a loose arrow that is right as it is |
| 3. Here We Go Again | A loop that never comes to rest, unless it is cut before its ring is taken away |
| 4. Round Table | A loop of three, where the rune with the way out is the diamond. The wrong way out has to be closed, but not first. The first of these rooms that clicking at random is slow to win |
| 5. Staring Contest | Closing a loop yourself. The right arrows leave the wrong rune a ring: the other one has to be made to blink first |
| 6. Mind the Gap | Two loops share a rune. The right arrows can rest with the wrong runes |
| 7. Echo Chamber | The arrow is right from the start and the runes aren't: send it away and bring it back |
| 8. Who Blinked | A loop is a step now, not the end: its dot builds a diamond next door. It has to be a dot before the loop closes |
| 9. Inside Job | Almost everything starts right. The way out is to break it, so that it rebuilds itself the other way round |
| 10. Thin Air | No example of what to build, and a rune has to become a dot before its loop closes |
| 11. Odd Couple | Both runes of a loop feed the altar, so they have to differ in the right way. The dot has to become the diamond |
| 12. Cold Comfort | The ring a loop needs has to be a dot first, for just long enough |
| 13. Six of One | Two altars, and one loop feeds both. The last ripple changes every rune that can |
| 14. Double Booked | A rune builds on its own loop, which only gives it what it needs once it has done without |
| 15. Where We Came In | The boss: every arrow is right from the start, and the runes aren't. Harder than any room before it, but with no bait: neither altar empties until both do. The last ripple runs through the whole knot |
| Are We There Yet *(secret)* | One knot of loops, almost right, where many turns set off a ripple that never ends |
| Well You Asked *(secret)* | Two altars with three runes each, one of them shared, and no example |

**The arrows are not the answer.** The first version of this world was too easy: a player with the first world's habits, who works out the arrows and turns each one right, could open six of its 13 rooms without noticing the loops. From Staring Contest on, that never works, in any order.

**Big rooms end big.** A ripple is a button press for every step, so most stay short. The long ones are saved for the last turn of a few rooms, where they feel like a win: six steps in Inside Job, five in Odd Couple, seven in Six of One and nine in the boss.

**What came before.** Ten rooms were first built on a rule of their own: runes that look at each other and match *jam*, and never cancel. The whole loop was worked out at once, and only the answer was shown. Testers could not tell what a turn would do, or afterwards what it had done. Glints, delays, a slower ripple and broken arrows each explained it a little more, and none of them helped. The rule was at fault, because no player could work it out one rune at a time. Without it three of the ten still had one solution. The other seven had several or no calm start, and were changed. Three were later built again, to be harder.

#### Checking a Room

Every new room answers these before it goes in:

| Check | Question |
|---|---|
| State space | How many pivots, and how many settings in all? (Three per pivot, multiplied together) |
| One solution | Is there exactly one, and does every pivot matter? |
| Deduction path | Can a player work out what each altar needs from what it shows, without turning anything? |
| Order *(rooms with loops)* | Does turning each arrow right, once, in any order, still fail? If it works, the loop is only decoration |
| Tempting wrong answer | What will players try first, and does its failure teach them something? |
| Failure legibility | Does a wrong altar show exactly what is left over, or does it only look locked? |
| Brute-force resistance | Is it under the limit for random moves? (See below) |
| One new idea | What does it teach or subvert that the room before didn't? |
| Ready for it | Does it need any idea that no earlier room has taught? Relay did, and was the hardest room for its first player until Hollow came before it |
| Clean layout | Do any lines overlap, cut through an altar or hide an arrowhead? Does anything cross the name and tally, whichever way the pivots point? |
| Big enough *(World 4)* | Could the puzzle have fit onto one screen? If so, it isn't big enough |
| Audio tell *(a bonus: the game must work muted)* | Can you hear a ripple apart from an altar that isn't empty? |

**Show an idea where it can't be missed, then ask for it where chance won't do.** A tester won the first rooms of World 1 by clicking at random and learned nothing, and then Relay asked for everything at once. With one or two pivots chance always wins, so the first rooms show each idea twice, and Rooms 4 and 5 have four pivots and a single altar. Two altars resist less than they seem to: each can be solved on its own.

**There is a limit on luck.** A player who moves at random for 30 moves may win at most this often, and the test works it out for every room:

| Rooms of a world | Won by chance, at most |
|---|---|
| 1 to 5 | 85% |
| 6 to 10 | 50% |
| 11 to 15 | 20% |

* **Two pivots are too few.** They have nine settings, so 30 random moves nearly always find the right one. It takes three, or an order that matters, as in Staring Contest. The very first room is no exception.
* **It is a floor, not a goal.** A room that chance can't win may still teach nothing. So still ask testers what a turn will do.
* **Several altars flatter a room.** Each can be solved on its own, and a player who leaves an empty one alone wins far more often than this says.

**The first room of a world should baffle.** Players felt that at the start of World 1, and every world should bring it back while it teaches. So put more on the board than they can take in, but let one move only ever do one thing. "What am I looking at?" is the good kind of baffled. "What just happened?" is the bad kind, and it sank the second world's first version. Excuse Me does this: two altars, two rings and an arrow that points at nothing, but whatever is touched changes only its own half.

**A new rule needs more than a new room.** The second world was built twice, because its first rule could be solved but not followed. So before a new rule gets a world:

1. **The one-rune test.** Can a player explain any change by looking only at that rune and what it looks at? If not, change the rule before drawing anything.
2. **Three ugly rooms first:** the rule alone, the rule in use, and the rule as a trap. No names, no polish and no fourth room until people understand these.
3. **Ask testers to predict, not to solve.** "What will happen if you turn this?" and "Why did that change?" Someone can open a door without knowing why, and so can a playerbot. Having one solution shows only that a room can be solved.
4. **Two strikes.** If two changes to how it looks don't clear up the confusion, suspect the rule.
5. **Polish last, from footage.** Go through it frame by frame, once the rule is right.

---

### 4. Sample Puzzle Sketch: *"Twin Echoes"* (Mid-Tier)

To see how clean a puzzle feels in practice:

* **Setup:** Two separate mini-graphs (**Left** and **Right**) both feed into a single **Exit Altar** (which requires **$*0$** to open).
* The **Left graph** is locked (you cannot edit it) and currently outputs **$*3$** (`Dot + Diamond`).
* The **Right graph** has 4 nodes and 2 rotatable bridge tiles. Currently, its output node points only to a $*0$ sink, so it outputs **$*1$** (`Dot`).


* **Current Altar State:** $*3 \oplus *1 = *2$ (`Diamond` remains lit; the two `Dots` cancelled each other out). The door stays shut.
* **The Goal:** Rewire the **Right graph** using your 2 rotatable bridges so its output node points to *all three* of the $*0$ sink, the $*1$ node and the $*2$ node ($\text{mex}\{0,1,2\} = 3$), forcing the Right output to become **$*3$** (`Dot + Diamond`).
* **The Payoff:** Both `Dot` and `Diamond` layers cancel at the Altar ($*3 \oplus *3 = *0$), the door flashes into a hollow ring, and opens.

---

### 5. What Later Worlds Bring

**Each world breaks a belief.** World 2 works because its loops show that something players were sure of was never true, and because that came from the rules they already had. New kinds of pivot can't do that: a diagonal one is the same verb at another angle. So they are ingredients, and something else has to carry a world.

| World | What players believe until then | What breaks it |
|---|---|---|
| 2 | The arrows decide the runes | Loops, which remember (see The Second World) |
| 3 | Runes stay where they are | Sliders (see World 3: Sliders) |
| 4 | What they can see is all there is | Rooms bigger than the screen (see World 4) |
| 5 | Things move one at a time, and an arrow without a pivot always points the same way | Wheels *(three rough rooms)* |

**Sliders passed the test.** Three rough rooms came first, and their players saw at once that there was a world in them. Most changes since have been to how they look.

#### World 3: Sliders

Some runes sit in a short slot, and the player slides them along it. An orange arrow already stops at the first rune in its way, so what arrows see needs no new rule.

* **The verb turned round.** A pivot changes what one rune sees. A slider changes what everyone else sees.
* **One move does several things:** it blocks one arrow, uncovers what was behind it, and steps into the view of a third.
* **The moment to build up to is an eclipse:** a ring slides in front of a diamond, and half the room changes its mind.
* **Every room stays on one screen,** because players must always see what a slide changed. Rooms bigger than that belong to World 4.

**Fifteen rooms,** a third each to teach, to turn an old habit into a mistake, and to mix the two. They are in order of difficulty, except that a new idea comes before the rooms that need it. Clearing Worlds 1 and 2 opens it.

| Room | | Idea |
|---|---|---|
| 1. Excuse Me | Teach | Slide a ring out of an arrow's way, once up and once sideways. Both were hiding the same dot, and one arrow has to be turned towards it first |
| 2. Down In Front | Teach | Slide one into view, once from above and once from the side: a ring can help as well as hinder |
| 3. Two Birds | Teach | One ring, and two altars that could use it |
| 4. Dont Mind Me | Habit | The first slide in a room with a loop. The arrows and the ring are right from the start and the runes aren't. In World 2 a turn did this; here the ring steps out of sight and back |
| 5. As You Were | Habit | The same with two pivots, and sending arrows away and back is not enough: the ring has to leave too |
| 6. View From Here | Teach | A rune that brings its own arrow sees something else wherever it stops, so it changes as it slides. Two do, on slots that cross, and the one on the crossing has to step aside first |
| 7. While You Are Up | Teach | The rule in use: one slide changes what three arrows see |
| 8. If It Aint Broke | Habit | Every pivot is right from the start. Turning one only hides that what slides is wrong |
| 9. Hold That Thought | Habit | A ring that is already in the right place has to step aside and come back, to let another rune past |
| 10. Nothing To See Here | Habit | Everything starts in its place, with no example, around a knot of loops |
| 11. Born In A Barn | Mix | Three sliders: a ring has to let another rune past, then close the way behind it, or that rune sees too far |
| 12. Musical Chairs | Mix | Three sliders that all want to get past each other |
| 13. Right Of Way | Mix | Two altars, and two runes whose ways cross |
| 14. No After You | Mix | Two altars tied together by loops, and two rings to cut them with |
| 15. You Are In My Light | Mix | The boss. A gate opens and shuts the line between the two altars, and the last ripple runs through both |
| Dont Get Up *(secret)* | | Two of its four pieces are right from the start, and both have to leave and come back. Few boards, and hardly any way through them |
| Budge Up *(secret)* | | One altar with three runes, and two rings that bring arrows, all in one knot |
| No I Insist *(secret)* | | Two altars, six pieces, and a good many turns that never stop rippling |

**How hard they are,** in presses for the luckiest simulated player who knows nothing, as in World 2: 20, 25, 30, 18, 51, 62, 116, 126, 138, 142, 261, 294, 561, 1,044 and 2,429. World 2's boss needs 1,254. From Dont Mind Me on, putting each piece where it belongs, once, never works in any order. The secret rooms need 593, 676 and 2,329. But they are mean in another way: a player who knows where every piece ends up, and only has to find out how to get there, needs 4,248, 4,957 and 2,735. For the boss that is 317. While You Are Up is one exception, and in View From Here and Right Of Way half the orders work.

Still to come: the square in an ordinary room.

How they work:

* **Where there are loops, a slide stops where it starts a ripple,** and the player steps that before sliding on. So whatever a rune passes really sees it pass: a ring that crosses an arrow cuts its loop, and the loop remembers. Without loops only the last stop counts, so nothing has to halt.
* **During a ripple, rings are grey and hold still,** as pivots do.
* **A rune can stop on every tile its slot covers.** At first it was every second tile, and the first player tried the one between.
* **No arrow may run over a pivot or an altar,** wherever the sliding runes are. The first version of While You Are Up had one on top of another. The test checks it.
* **No two runes can be in the same place,** so they don't pass through each other. That is the whole rule. At first a ring also had to keep a tile clear around it, because it is drawn wider than a tile, and that felt arbitrary. Now rings side by side scooch over and wobble, and a little further if one looks at the other, to fit the arrowhead. It is only drawn: each is still in its own place. The rule makes order matter without a loop: Hold That Thought and Born In A Barn can't be solved by putting each piece right once. One that can't move bumps into what is in its way and falls back.
* **A rune can bring one arrow,** drawn in orange, which always points the same way.
* **A rune that slides is held by an orange ring, in a grey slot** with a dot at each stop. The slot is narrower than the ring, because sliders take up a lot of room. The ring is a pivot's, made bigger: orange is what you can move, and grey never changes. Where two slots cross, each keeps its whole outline, or a rune would seem able to turn the corner.
* **Two looks came first.** A bare rune on two thin lines didn't look as if it could slide. A car on a railway did, but it was a picture of a thing in a game that has only signs, and it stood out.
* **Drag the ring,** or click or tap a stop to bring it there, or the ring to move it on by one. At the end of its slot, or after bumping into another rune, the ring turns round, so clicks alone take it there and back. Where two slots cross, the nearer ring comes. Arrows change as it passes each stop, but a whole drag is one turn to undo, and a room only opens once the ring is let go.

To settle:

* **Order has to matter.** Without loops, only where things end up counts, so players can put each piece right once, in any order. That is what made the first version of World 2 too easy. Here sliders that block each other's way fix it, or loops do.
* **What can slide.** A rune with no arrows of its own is always a ring, so rings come first. But every arrow that a ring blocks sees the same thing, which soon runs out of ideas. Any other rune has to bring its arrows along. Those move, so they can't be grey.
* **Grey must never change.** So no slot may cross a grey arrow. Nor the part of an orange one between its rune and its pivot, which never changes either.
* **A rune left looking at itself,** because what stood between its pivot and itself has slid away. Pivots skip that direction when they turn, but this one hasn't turned.
* **Whether the slots read as something to slide in** to somebody new.

#### World 4: Bigger Than the Screen

**World 4 used to be everything left over:** big rooms, diagonal and eight-way pivots, wheels, and every rune up to the crown. That is too much to teach in 15 rooms. Ten more rooms wouldn't have helped, because nothing held the list together. So it is now two worlds, each with a belief of its own to break.

**The belief is that what you can see is all there is.** An arrow runs off the edge of the screen, and something out there answers it. That is also how the first room should baffle. See Big rooms, above, for what they need.

Its ingredients, in this order, are two pivots that reach further:

* **Diagonal-only pivots** reach places that straight ones can't: three ways each, set at 45°.
* **Eight-way pivots** are more *choice*: seven ways each, because one of the eight points back at their own rune, so five make 16,807 settings.
* **Both have a spike for each way they can point,** so they tell themselves apart, and what they can do, at a glance. An ordinary pivot has none.
* **Runes go up to the square with a dot,** which waits for the boss: a new rune is a bigger event than a bigger room. The square comes before it, in Robbing Peter. Everything above belongs to World 5.

**A room is big enough only if its puzzle could not have fit onto one screen.** One screen has held 25 pieces, counting runes, pivots and altars (Staircase), so a room here has more, and only those that an altar could ever rely on count. `tools/sliders/find.rs` finds them: it squeezes small puzzles until each fits on a screen, puts two or four side by side, and ties them together so that an altar on one relies on a pivot on another. Then it tries to squeeze the result onto one screen. It can't prove that a room doesn't fit, only fail to do it.

**It should feel like a Rube Goldberg machine.** World 4 teaches few new rules. What confuses players at first is losing their bearings: they have to keep a bigger picture in their head than the screen can show. So its teaching rooms teach where things are, not what they do.

**When a ripple leaves the screen, the view draws back** until the whole room is in sight, and comes back a moment after it ends. It can't follow, because a ripple can leave in opposite directions at once. Players can draw back by themselves too, by zooming out, here and in the overworld. At first they couldn't, because keeping the room in their head is the puzzle, but everyone can zoom in, so not being able to zoom out would seem a fault. Everything is half as big from there, so it is for finding the way, and the screen for working things out. Zooming in leads to where the player points, and out of a ripple early. The giant paintings fade meanwhile, or they would be seen whole, but what the player has lit stays.

**One turn should send a ripple spidering out,** through many runes and over the edge. The chain reaction is the reward, so a room where little happens is a weak one, however clever.

**Fifteen rooms,** a third each to teach, to turn an old habit into a mistake, and to mix the two. Clearing Worlds 1 and 2 opens it.

| Room | | Idea |
|---|---|---|
| 1. Is Anyone There | Teach | An arrow leaves the screen, and each turn does one thing |
| 2. Trouble Downstairs | Teach | A good turn up here spoils an altar down there |
| 3. Cutting Corners | Teach | Diagonal pivots, two of them, beside a straight one |
| 4. Friend Of A Friend | Teach | What an arrow needs over there may have to be made first |
| 5. Spoilt For Choice | Teach | Eight-way pivots. The right way sends a ripple through ten runes, in six directions |
| 6. None Of My Business | Habit | The pivot beside an altar is the one that fixes it |
| 7. That Was Fine Before | Habit | An arrow that is right stays right |
| 8. Robbing Peter | Mix | The square. Painting: two altars at once |
| 9. Look Away Now | Habit | An open altar is finished with. The first loop |
| 10. Pass It On | Habit | Every arrow is right, and the runes are not |
| 11. Crossed Wires | Mix | An open altar breaks from afar. Painting: a diamond |
| 12. Round The Houses | Mix | One ripple opens both altars. Painting: five laps |
| 13. Can You Hear Me | Habit | An arrow that is right has to leave, for a ripple on the other screen |
| 14. Full Circle | Mix | A loop over both screens, which the player builds and then starts. Painting: a diamond with a dot |
| 15. The Bigger Picture | Mix | The boss, and the first square with a dot. Two altars pull against each other, and the way out is on the other screen |
| Two Steps Back *(secret)* | | An altar that is open holds the wrong pair |
| Not That Way Either *(secret)* | | Both ways round go on for ever |
| No Good Deed *(secret)* | | Nine turns, and a good many others never stop rippling |
| Borrowed Time *(secret)* | | Two arrows that are right have to lend each other a ring |

**How hard they are,** in presses for the luckiest simulated player, as in World 3: 17, 16, 32, 20, 24, 39, 52, 81, 152, 220, 214, 272, 357, 390 and 276. The secret rooms need 132, 414, 697 and 2,182. Three things are out of order on purpose:

* **Cutting Corners comes before the two that are easier,** because they need diagonal pivots.
* **Pass It On comes just before Crossed Wires,** though they are as hard. Look Away Now, Pass It On, Round The Houses, Can You Hear Me and Full Circle share a trick: something that is right has to be spoiled, lend a rune, and come back. It would have been four times in a row.
* **The boss is easier than the two before it for a player who knows nothing,** because it has no loop, but it has by far the most boards, 3,087. Watch whether it feels like a boss.

**The search found them,** and could not squeeze any onto one screen. Twelve judges and a skeptic picked them from about a hundred. Two were changed since:

* **Cutting Corners had two pivots,** and chance won it 99% of the time. One of its grey arrows became a diagonal pivot, and now it is 68%.
* **Full Circle got one more grey arrow,** so that one of its altars can hold a diamond with a dot. No other room had a place for the last painting. That also made it a little easier.

**Nobody has tested them.** They have only been solved by a search and played by scripts. Ask whether looking around is fun or feels like work, on a phone too, and whether anyone gets lost for good. Some rooms also have an altar to themselves that one turn solves, which is an errand and not a puzzle.

**Two spare bosses** are in `levels/fourth/`, outside the order: Make Yourself Scarce, with a loop, and In Four Minds, four screens big.

**The rough rooms that came first are in `levels/bigger/`,** and need only ordinary pivots. They test whether looking around is fun, and no more, because every one of them could fit onto one screen:

| Room | What it tries |
|---|---|
| 1 | The rule alone. Both arrows turn on this screen, but one has to be aimed at a rune that is out of view |
| 2 | The rule in use. A rune over there has a pivot of its own, and has to look back at this screen |
| 3 | The trap. Two dots feed the altar here and ought to cancel, but something over there feeds it too |
| 4 | A breather: two pivots again, but the far dot makes a diamond |
| 5 | The other screen is below |
| 6 | A turn here changes a rune there, which spoils one here that was right |
| 7 | An altar on each screen |

Room 1 can be won by turning things at random, as any room with two pivots can. What matters is whether players wonder where the arrow goes. In room 6 the middle of the ripple is out of view, so watch whether people see what changed. **Ask before each look over: what do you expect to find there?**

**When a room is won, the view goes back to the altar** if none is in sight, because the last turn can be a screen away.

#### World 5: Wheels

**The belief is that things move one at a time.** With it goes another, which sliders teach: that an arrow without a pivot always points the same way.

**This world is made of triangles.** Every other row of runes is half a tile along, so arrows point six ways, none of them straight up. On squares, an eighth of a turn doesn't fit the grid: the corners are further out than the sides. Here a sixth of a turn always does, so a wheel can be any size, and every arrow on it stays on the grid. It also makes the world look like no other from the first room.

**A wheel carries runes round in a circle.** It is a slider whose slot is a ring, with up to six runes in it that all move together. An earlier plan had it as several pivots on one rune, which was fiddly more than strange.

* **Runes can bring their own arrows,** which swing with them. So a turn can change what a rune sees and who sees it, which pivots and sliders only do one at a time.
* **What rides together stays together.** Arrows between two runes on the same wheel never change, so they are grey, and a wheel can carry a small machine about. That can be a loop with what it remembers, to plug in somewhere else.
* **Some arrows never move, but see whatever comes past.** Without them, only pivots could look at a wheel, and each pivot brings more settings than one altar can rule out. They are grey too, and dots lead to where a rune could ride into view.
* **Putting one right spoils another,** so players fit a whole shape.
* **A wheel has six settings,** however many runes it carries. Four make 1,296.

**It turns both ways that players know already.** The middle is an orange ring, as on a pivot: a tap turns the wheel one place, and the other button turns it back. Or they take a rune on the rim and drag it round, or tap it, as on a slider. A wheel as big as the room needs both, because its middle may be off the screen.

* **Each rune has a short grey stub** on the middle, pointing at it, so the wheel reads as one thing and shows which places are empty. Spokes all the way out would look like arrows, and get in the way of real ones.
* **No arrow that moves passes over the middle,** because it would seem to start there.

**Most rooms are big,** because wheels are cramped on one screen, and World 4 has taught players to find their way by then. Two by two screens is the usual size. Three by three is World Nimbaba's, unless a room here earns it. The extra space is for longer arrows and bigger wheels, not more of them, because settings multiply.

Ways to be sneaky with them:

* **A wheel can be as big as the room,** with its middle where four screens meet. Each turn carries runes from one screen to the next.
* **An arrow that points outwards sweeps the room** like a lighthouse, and can land on something screens away.
* **An empty place is a tool too.** It lets an arrow through, so a wheel can be a shutter.
* **An arrow can point inwards,** across the wheel. It sees the same rune opposite it for ever or, if that place is empty, out of the far side.
* **Wheels can cross.** Where they do, a rune on one blocks the other, as sliders block each other, so the order matters. Each keeps its whole outline there, as slots do.
* **A rune in the middle that looks all six ways** sees everything on a full wheel, however it's turned. Turning only matters to it through what the others see from where they are.

**The crown ($*8$), its boss,** is that last one, and the only wagon wheel: its spokes are six real arrows, and the orange ring in the middle holds a rune, as a slider's does. Six spokes can only make a square with a diamond, so a crown needs two more arrows, which reach past the wheel. Turning never changes which runes it sees on the wheel, only what they show. So it arrives once, as the square did in Knock.

**It is Uneasy Lies The Head** (`levels/uneasy_lies_the_head.lua`), with two wheels, two pivots, one altar and 1,296 boards. Only the board that opens it has a crown.

* **The wheel is a star,** and nearly all of it never changes. Its points are 0 and 1 in turn, so every rune on the rim always sees both. Each also sees the smaller runes on the rim, except the one across the wheel, which would take an arrow through the middle.
* **So three runes are always 2, 3 and 4.** The other three would be 5, 6 and 7, but each lacks the one across from it and has to find it outside. The middle shows 5, and 1 more for each that has: 5, 6, 7, crown.
* **Nothing cancels the crown.** An altar fed by an 8 needs a second one. That takes another 8 arrows at least, and a grey one would spoil the surprise. Instead a rune beside the altar (H) looks past it. H also sees everything from 0 to 4, once the rest is right, so it should be 5. But while the middle is 5 too, H is 6. That also shows what a crown is: more than anyone here can count.
* **How to work it out:**
    1. The altar has a dot, H and the 4 that the wheel looks for (T4). T4, T3 and H always see a ring and a dot, so T3 is 2 or 3 whatever happens. T4 and H both see it, and H sees T4. That leaves one way to cancel: T4 is 4 and H is 5.
    2. H has to see a 2, which can only be T2. T2 needs L to be a dot, so L must see a ring. T4 needs a 2 as well (M), which already sees the dot in L, so it needs a ring too. That settles both pivots.
    3. T4 also needs T3 to be 3. So T3 needs the diamond on the second wheel, which can stop in two places that T3 sees. In the nearer one, its neighbor sees a dot and spoils it. So it has to be the other, seen through the gap.
    4. H is now 6, because the middle is 5. So one of the three must find what it lacks, and the places for 2, 4 and 3 are in their order. They all do at once.
* **The title is a joke about the last turn but one.** With all else right, turning the second wheel to the nearer place crowns the middle for a moment, and then it falls.
* **Chance hardly helps.** 30 random moves win 0.7% of the time. The luckiest simulated player takes about 1,400 presses, and World 3's boss about 2,400. Four pieces with six settings each can't do much better: moving at random takes about 1,500.
* **Its rim is darker than other wheels',** because the grey arrows between neighbors run right along it.

**Three rough rooms are in `levels/wheels/`:** two wheels whose runes bring arrows (Round The Houses), one that carries a loop, where the right setting only works if the loop remembers the right thing (Carry On Regardless), and one as big as the room, with gaps to look through (Mind The Gap).

**The rooms,** in `levels/fifth.lua`:

| Room | | What it does |
|---|---|---|
| 1. One Good Turn | Teach | A wheel alone, twice. One arrow that never moves waits for the rune with a dot, the other for the empty one |
| 2. Take It For A Spin | Teach | One rune on each wheel, whose own arrow swings round with it |
| 3. A Turn For The Worse | Teach | Both at once. Each wheel works on both altars, so putting one right spoils the other |
| 4. Nothing In It | Teach | One arrow looks through both wheels, and has to get out at the far side |
| 5. Meet Me Halfway | Teach | A pivot has to find the wheel, and the wheel has to bring it the right rune |
| 6. Baggage Reclaim | Habit | The wheel carries a loop, so the right setting isn't enough |
| 7. Been There Done That | Habit | Everything is right from the start but the runes. The wheel has to go all the way round, and it is full, so turning it looks like it changes nothing |
| 8. Wrong Way Round | Habit | The same place, reached the other way round, leaves other runes in the loop |
| 9. So Far So Good | Habit | An altar that looks finished has to be broken |
| 10. The Bigger They Are | Habit | A wheel as big as the room, with its middle near where the four screens meet. Its arrows can close a loop from one screen to another, so the right setting can stay shut |
| 11. Cross Purposes | Mix | Two wheels cross, and each is in the other's way, so the order matters |
| 12. Round The Bend | Mix | Two wheels, and one carries a loop |
| 13. Wheels Within Wheels | Mix | A wheel with a loop, inside one as big as the room |
| 14. The Wheels Came Off | Mix | Three wheels, and one carries a loop. Some ripples never end |
| 15. Uneasy Lies The Head | Mix | The boss, and the first crown |

**How hard they are,** in presses for the luckiest simulated player who knows nothing, as in World 3: 28, 30, 32, 47, 57, 74, 100, 142, 156, 222, 290, 424, 944, 1,508 and 1,442. From Baggage Reclaim on, putting each piece where it belongs, once, the shorter way round, never works in any order. But in three of them (Baggage Reclaim, The Bigger They Are and The Wheels Came Off) it always works if the wheel that remembers goes the longer way, four places. Watch whether players learn that as a trick: Wrong Way Round and Round The Bend did too, until they started elsewhere. The crossing wheels come before the two wheels with a loop because the loop makes those harder.

The first two and Been There Done That fit one screen, the rest up to Wrong Way Round are two screens wide, and the others are two by two. No rune goes above a diamond, which leaves the bigger ones to the boss. None of these rooms has been played by a person yet.

To settle, by playing them:

* **Whether wheels feel new after sliders.**
* **Whether one turn changes too much to follow.** Most wheels have one to five runes, and only the one in Been There Done That is full.
* **Whether players reach for the middle or the rim,** and whether dragging round a curve works under a finger.
* **Whether triangles are a surprise or a chore.** The arrow keys zigzag to go up and down.
* **Whether wheels can pass runes to each other** where they cross. Then a room is no longer a list of settings but an order of runes, which the rules and the test can't handle yet. It is probably for World Nimbaba, if anywhere.
* **Whether the crown's room can be read.** Any crown needs 36 arrows in all, because each smaller rune below it needs its own. Its room has 60, of which 38 are the star.
* **Wheels can repeat.** If the same runes with the same arrows are evenly spaced, a turn changes nothing, and a room would seem to have more than one solution.

**Only in World Nimbaba,** where the rules bend:

* **Misère inverters:** a corrupted floor tile that flips the altar's lock condition. Instead of cancelling everything to $*0$, every sub-graph must resolve to pure $*1$s (`Dots`) in parity.
* **Nim-multiplication ($\otimes$) prisms:** two beams passing through a prism fuse non-linearly ($*2 \otimes *2 = *3$, visually turning two `Diamonds` into a `Dot + Diamond`).

**Set aside:** walls and one-way conduits. A wall would be a new rule, and a fixed rune already blocks an arrow's way.

**Ruled out:** arrows that turn by themselves when a ripple passes. They would look spectacular, but the true ending needs an arrow to move by itself once, for the first time (see Two Altars).

Fixed arrows can already run diagonally.

#### Puzzle of the Day

**Everyone gets the same small room each day,** reached from the overworld, and can share how it went. It is outside the worlds and has no secrets.

* **The runes answer only when the player knocks on an altar.** Arrows turn, undo and redo freely, and a white pulse waits on each one that has moved. A knock sends the whole ripple through at once.
* **The score is how many knocks the door took.** Five scratches light up, one a knock. After the fifth the player can go on, and the door still opens: there is still no fail state.
* **This bends one rule, here only:** turning is free, but seeing the answer costs a knock. Without that, a room can be opened by fiddling, and there is no result to compare.
* **Once the door opens, the room is like any other,** so players can retrace what they did. The count stays.
* **The pulses give nothing away.** They wait on every arrow that has moved, whether or not it will change anything.
* **The altars turn orange while arrows are waiting,** because orange is what you can use now. Undo never takes back a knock.
* **Only the first world's rules,** with no loops and no square.
* **Its altar is in the overworld.** It is open to players who know the rules, until they have solved today's room and left it. Then it shuts until the next one, at midnight on the player's own clock.
* **Leaving early doesn't shut it.** The room is as it was left, knocks included, so leaving is no way to get them back.
* **The score and the streak are saved, but never shown in the game.** The save has each day's knocks, and the streak is counted from those. The scratches in the room are the only count a player sees.

**Knocking is on trial.** Everything is in view, so a careful player can open the door on the first knock. If nearly everyone does, there is nothing to compare. Three rough rooms test this, on people who have finished World 1:

1. Write down how many knocks each room took each person.
2. Before a knock, ask what will happen.
3. Say nothing about the altar. Whether people find out that they can knock is part of the test.

If nearly everyone scores one, make the rooms harder once. If that doesn't help, drop knocking.

#### New Game Plus *(planned, not built)*

**The same rooms again, one world at a time, each against a burning fuse.** If the fuse runs out, the run is erased. Another can start at once.

* **The worlds come in order,** and each opens when the one before it is beaten. There are no secret rooms, memories or scenes from the altars, and K does nothing.
* **Each world has one fuse for all its rooms,** so time saved in an easy room can be spent in a hard one.
* **It burns only while a room is unsolved.** It stops when the last altar empties, and starts again when the next room appears, or when a change shuts the door. A solved room still waits for the player, here too.
* **Starting a world commits the player.** Until its last room is beaten, the globe doesn't lead out, the switchboard is closed, and quitting erases the run. Switching to another window doesn't stop the fuse.
* **Between worlds the run is safe,** and can wait for another day.
* **The ordinary save is never touched.** Rooms, secrets, the endings seen and the number of finished runs all stay.
* **It opens once Your Move has been seen,** and a finished run ends at the False Altar, with The Coronation (see Which Ending). No fuse burns there.

**What the player sees** is the fuse and bomb that already mean erasing a save, so it needs no words or numerals:

* **The fuse runs along the top edge** to the bomb, with a knot for each room, spaced by how long that room should take. If the spark has passed this room's knot, the player is behind.
* **It hisses faintly,** and stops when the spark does.
* **An altar of its own in the overworld leads there,** with an unlit fuse around its frame. Beyond it is the run's own overworld, where a fuse hangs from each world's altar, so that nobody is surprised.
* **When it runs out,** the screen flashes white and goes dark, the altars say one line, and the player is back in the run's overworld with only World 1 open.
* **The altars' lines:** "Do take your time" as the first fuse is lit, and "Oh was that yours" when one runs out. A finished run needs none, as The Coronation has its own.

| World | Fewest turns | Steps taken by hand | If every move is known | First fuse to test |
|---|---|---|---|---|
| 1 | 57 | 0 | About 2 minutes | 10 minutes |
| 2 | 64 | 101 | About 3 minutes | 15 minutes |
| 3 | 65 | 32 | About 2.5 minutes | 18 minutes |

The turns and steps come from solving the 45 rooms. The times are guesses: 2 seconds a turn and half a second a step, and then 30, 45 or 60 seconds a room to think, rounded up. Worlds 4 and 5 get theirs once their rooms exist.

**It breaks three rules:** there is no fail state, nothing hurries the player, and starting over takes intent. That is fair only because the player asks for it, as with secret rooms. So nothing outside it may need it, apart from The Coronation.

**What could go wrong:**

* **It may test memory more than thinking,** as every room has one solution. Mirroring the rooms would spoil a player's notes without new puzzles, but that is for a second, harder run.
* **Losing late costs a lot:** failing World 3 means up to 25 minutes of fuse to get back there. If testers stop after one loss, look at this first.
* **Players may fear for their real save,** because the bomb has always meant erasing it. Show them the ordinary overworld, intact, the first time that they leave a run.
* **Holding Esc must erase only the run** while one is being played.

**Test it before building it.** Play World 1 straight through with a stopwatch, without notes, and have two or three people who have finished it do the same. Set the fuse so that about half would fail the first time, and ask whether they would go again. If they wouldn't, no other length will save it.

**A crash doesn't end a run.** While a world is being played, the game keeps a recovery save: the room, and how much fuse is left. It is written at every turn and every second, and removed when the world is beaten.

| How the game stopped | What it can tell | Next time |
|---|---|---|
| The player quits, or closes the window | LÖVE calls `love.quit` first, so the game knows | The run is erased |
| The game hits an error of its own | LÖVE calls `love.errorhandler`, so the game knows | The run is recovered, as often as it takes |
| Lost power, a frozen computer, or a force-quit | Nothing. They all look the same | Recovered, once in each world. The second time erases the run |
| A browser tab is closed, or a phone drops it | Nothing it can trust | The same: once in each world |

* **The player comes back to the start of the same room,** with the fuse as short as it was. Nothing burned is ever given back, so there is no second try at anything. The browser only keeps saves every two seconds, so up to that much may return there.
* **The fuse stays unlit until the first press,** so that nobody loses time while finding their place. An unlit fuse is also how the game shows that it has recovered a run.
* **It can still be used to pause.** A player can force-quit, think for an hour and come back. But that loses whatever they had turned in that room, and works once a world, so it isn't worth forbidding at the cost of honest players.
* **Running out is saved before it is shown,** so pulling the plug as the bomb goes off changes nothing. Nor does it bring back a run that was quit.
* **Still a trap:** a computer that shuts down in an orderly way may close the game as a player would, and that ends the run. Test it on each system.

---

### 6. Soundscape: an Occult Oscilloscope

The board sounds like a subterranean machine waking up in the dark. Every sound is **tactile, slightly uneasy and rule-bound**:

* **Never a reward:** no fanfares, scales or friendly dings. A win satisfies an ancient equation. A solved room may sound content, but that is how the machine is now, not applause: it lasts as long as the room stays solved.
* **Never a hint:** sound repeats what the screen already shows. It never points at an answer.
* **Never needed:** the game is fully playable muted. No spoken words, either.

| When | Sound |
|---|---|
| Always | A faint drone: the room is powered on. There are twelve, shuffled: six that hold still, from mains hum to struck metal, and six that move, from a pump to a far-off siren. They take turns, one of each sort, every half a minute or so. There were six, all much alike, which each stayed for a minute or two and took 20 seconds to change, and a player who finished World 2 never noticed that they did |
| The cursor moves | A dry relay click |
| A pivot turns, or the room resets | A heavier solenoid clack |
| The cursor or pointer lands on a rune | One texture per layer, stacked: $*1$ static pop, $*2$ hollow wooden knock, $*4$ gritty square-wave buzz, $*8$ wavering shortwave whistle |
| The rune is $*0$ | A deep, muffled beep, as if from several rooms away. It used to be dead air, drone and all, which sounded like a fault |
| That rune can change | Its texture bounces a few times, like the bus. After a $*0$, only the bounces are heard |
| That rune is fixed | It is cut short, with no bounces |
| The $\text{mex}$ ripple | A tick per step, climbing in detuned whole tones and speeding up. Where the player takes the steps, every tick is the same |
| Layers cancel at the altar | An implosive *thwip* |
| The altar reaches $*0$ | Silence, then a deep clunk as the door unlatches. The drone drops an octave |
| A rune hops in a solved room | A soft, round thump, on two pitches in turn. It quietens over some seconds, for players who stay to think |
| Redo | The same clack as a turn |
| Undo | The start of the last sound, backwards, with a tape squeak |
| The altar still holds a rune (the "bouncy network") | That rune, muffled and bouncing, over a quiet comb-filtered hum with a pitch for each of its layers. The bigger the rune, the higher the hum, and it slides from one to the next: the altar is complaining that it hasn't been fed. It is never helpful about it: the hum only repeats the rune, so it grumbles at right moves too, when a rune has to grow before it can go. It must not become a hint. Only ever a rune that an altar shows, one at a time: if altars show different ones, each bounce picks one at random. They used to be added together, so a dot on one altar and a diamond on another sounded like a diamond with a dot. Bounces never fall into a rhythm, and the hum swells and sinks, because anything that repeats exactly becomes maddening while a player thinks |

The bouncy network follows the altar because the game has no traps to warn about, and a "one move from solved" signal would leak answers.

**Later:** vowel-like murmurs when a rule resolves, cold numbers-station bells, rice-diode ticks (brittle *zip-pop* bursts), and a three-pulse sonar ping from unsolved Tier-3 doors in the hub.

---

### 7. The Secrets *(spoilers)*

The first four worlds' secret rooms are built. The rest is a plan, and what the game is really about waits for a full writing pass once the mechanics and the levels are done. Until then, nothing in the game should confirm it or rule it out.

#### What They Open

* **The secret rooms are a world of their own:** 1, 2, 3 and 4 in the first four worlds and 5 in World Nimbaba, which makes 15. World 5 has none.
* **World Nimbaba opens once all ten in Worlds 1 to 4 are beaten and the player has reached World 5's eighth room.** So its rooms can use wheels, which World 5 has to teach in its first seven, and it is still the other way on for a player who is stuck later in World 5.
* **Beating its five rooms leads to the true ending.** They are the real final boss: nine screens each, three by three, mean, and using and subverting everything from Worlds 1 to 5, with Misère inverters and nim-multiplication as well.

**Still open:**

* **The crown is World 5's boss's to show first,** but a player can be in World Nimbaba before that, and multiplying can make one: a square times a diamond is a crown.
* **Nine screens are past the limit** of four that World 4 set, which was about what players can keep in their heads. Here that is the point, but the number of settings has to stay where the test can try them all: more wires, not more pivots. The view would have to draw back three times as far, which has to be legible on a phone.
* **Misère may be the clue to the true ending.** It is the form of Nim where whoever moves last loses, and the True Altar is beaten by not making the last move.

#### Memories *(placeholders, from a playtester's idea)*

Every five rooms, a dead sector of the machine comes back, after the door and before the next room. Two seconds of dark and silence come first, and then it takes under 20 seconds. Any press skips it, but not in the dark, when nobody has seen yet what they would skip. The fifth, tenth and last room of a world become places to stop and breathe.

* **What happens:** on a scope, a noisy trace drifts until it locks onto a grey one. Then two runes crackle out of static, one after the other, and the altars add a line in the script: short, and never quite pleased.
* **The sound is what the scope shows:** the tone has the trace's shape and bends until it locks, each memory has one more wave than the last and is as much higher, the two runes sound as they do anywhere, and the altars mutter each letter at a pitch by its place in the alphabet, as a numbers station reads out numbers, but low and sagging. They are grudging even when they praise. It was a quick tick at first, which sounded cheerful.
* **The runes are coordinates.** With nothing above a diamond with a dot there are 16 pairs, and five worlds have 15 memories. The one that is never given is two rings, which is nothing. All the others also cancel to that. So whoever collects them finds the one place that nothing points at, which is where It is (see What It Is About). This is settled, and was of course the plan all along. World 4's are 2 and 0, 3 and 2, and 1 and 3. World 5 has to use up the three left: 0 and 1, 2 and 1, and 3 and 3. What is there is still open.
* **World 4's lines,** placeholders like the rest: "You seem to have lost your way", "You were better on one screen" and "We can see you from here".
* **World 5's:** "Going in circles suits you", "You have made us quite dizzy" and, after the crown, "That was never yours to wear".
* **No line may hint at a puzzle, or say what the game is about.** All of them are for the writing pass.
* **Once each,** the first time that the room is beaten. `love . memories` shows them all.

#### Finding One

Every trigger is something the player does to a room, on purpose. It never depends on how fast, on pointing, or on a second solution.

| World | Triggers to try |
|---|---|
| 1 | Built: beating Knock puts a K on a key |
| 2 | Built: a *wrong* thing to do is the key, and a painting shows it. In Cold Comfort, follow a ripple that never ends for five laps. In Odd Couple, leave a dot on the altar, which holds a diamond on every other board |
| 3 | Built: a rune standing in the right *place*. Small altars are painted on the floor of a slot, some of them under a ring. In Born In A Barn a dot has to stand one stop past the answer, in Musical Chairs a dot where a ring starts, and in Right Of Way two rings at once |
| 4 | Built: the room is the painting. In Robbing Peter two altars hold a diamond with a dot and a dot, in Crossed Wires one holds a diamond, in Round The Houses a ripple goes round five times, and in Full Circle an altar holds a diamond with a dot |
| Nimbaba | The rules of the overworld itself |

Left out:

* **A cleverer second solution,** because every room has exactly one.
* **Catching a moment.** It would be a test of timing.
* **Pointing.** It never changes anything, and touch screens can't do it.

**Finding a secret and going in are two things.** Doing what a painting shows only brings a K to the toolbar in that room, as beating Knock does in World 1, and lights up the painting. K leads in, and back out. The altar stays as it is. At first it opened straight onto the secret room, which looked just like a win. A player got there by being nearly right in Odd Couple, where the board that the painting shows has the same arrows as the answer, went through, and thought it was the next room.

* **So a secret may be found by accident,** but nobody enters one without choosing to.
* **It stays found,** in the room it belongs to, and in the save.
* **K blinks for twenty seconds when it comes,** like the globe, and never again.

**The paintings in World 2** are there from the start, so both secrets can be found the first time through. Each is of an altar standing open, with what opens it inside: a rune, or five scratches.

* **They are in late rooms,** where players know better. In Here We Go Again, where players first meet a ripple that never ends, a painting that says to keep going would teach them the wrong thing.
* **Taking one for a clue to the room itself is fair,** because all it costs is a visit to a mean room.

* **The scratches light up, one a lap,** so a player who has begun can see that it is going somewhere. Stepping back puts them out again.
* **The room it was found in is as it was left** when the player comes back.
* **The painting is white once its secret is found,** and in color once the secret room is beaten.

**The paintings in World 3** turn World 2's round. There an altar is left holding a rune. Here the rune is brought to the altar.

* **Most are under something.** Only a player who moves a ring away sees what it stood on. Nothing says to look, but sliding rings about is what the world is for.
* **The first is in plain sight,** so that players learn what one looks like before they have to look for it. The second is hidden, and the third is one of each.
* **An empty one wants a ring,** because a ring is nothing.
* **Gold corners light up around a rune that fits,** so a player with one of two can tell that it counts.
* **Only once the ring is let go,** as with solving a room. A drag that passes over one does nothing.

**The paintings in World 4** are World 2's again, an altar with what opens it inside, but as big as the room. They lie behind the whole puzzle, so each screen shows a few dim strokes that mean nothing by themselves. A player who looks around finds that they have been inside the painting since the first second. So the belief that this world breaks is broken by something that was in plain sight.

* **What they ask for is what World 2 taught,** because World 4 opens along with World 3, and its players may not know that one's paintings.
* **Four, each a little less honest:** a diamond, with its point on one screen and its foot on the other. Five scratches, two on one screen and two on the next, with the last across them all. Two altars, one to a screen, with a different rune each, both at once. And a diamond that looks just like the first, until the player notices the blot in the middle of the room that makes it a diamond with a dot.
* **With two altars, each lights alone,** so a player can see that half of it is right.
* **Always fainter than a grey arrow, even lit,** and it runs where tiles meet, while arrows run through their middles.
* **Never an empty altar:** that only means something in World 3.
* **The two altars come before the plain diamond,** because the rooms are in order of difficulty. Watch whether that makes the first painting too hard to read.
* **A room can only have one if its altars hold those runes on fewer than 1 in 20 boards,** and not at the start.
* **To watch for:** whether anyone takes it for walls, and whether anyone notices it at all. Ask afterwards what was behind the arrows. If two changes to its shade don't settle it, use the one that came second: a life-size picture of another part of the room, hung out of its sight, with other runes in it.
* **Ruled out:** an arrow aimed at a small painted altar. A stub means that nothing is there, and that must stay true.

**Hinting that something is left:**

* The switchboard shows how many secrets each world has left. It never says where to look.
* Seen, never only heard. Sound may repeat it.
* Only inside the game.

**Saves** keep secrets apart from rooms cleared, and from which ending was seen. Seeing the False Altar never costs anything. The map must tell "cleared" from "nothing left here".

#### What It Is About

**This was always a two-player game.** In Nim, a position worth $*0$ is lost for whoever has to move next. The grey arrows are the other player's moves, already made. Players answer them until the altar holds nothing, which leaves the other player to move and lose. Then the door opens, and by going through it, players take that turn themselves. Every time.

* **Where the runes go:** nowhere. The altar doesn't eat them, though the word "altar", the *thwip* and the README's "Leave nothing on the altar" may let players think so. Players build the reflection of what the other one put down, and twins vanish.
* **What It is:** everything is what it cannot see, so It is whatever is missing from everyone's view. It can never be pointed at, and the game never shows or names it.
* **What the doors are:** how It avoids losing.

**Hidden in the names:** letters are numbers built like runes, so words can cancel as altars do. BABA comes to exactly $*0$, which makes NIMBABA worth the same as NIM.

#### Two Altars

* **The False Altar** appears when Worlds 1 to 5 are cleared. It is the normal ending.
* **The True Altar** appears once all 15 secrets are beaten (see What They Open). Players win by solving it and *not* going through the door.

At the True Altar, players who stay see:

1. The hopping slows, then stops.
2. A rune that can never change hops.
3. A grey arrow turns by itself. It has had to move at last.
4. The altar fills.

This breaks two rules players have learned to trust: grey never changes, and a solved room waits for them. It may only ever happen here, once, or those rules stop meaning anything. So until then:

* A solved room must never hurry players, or hint that staying does something. Staying at any other door does nothing, Knock's included, where this was first going to happen.
* No room before World 5's boss may show $*8$.

**Still open:**

* What fills the altar. It was a $*8$ nobody had seen, but World 5's boss now shows one first.
* What happens after It moves. Are players let go, or do they now lay the grey arrows for somebody else?
* How long to wait, and how anyone would think to. The clue has to be fair, and wordless.

#### Endings on the Shortlist

Nothing here is settled, and nothing should be built yet. Until it is, Two Altars above stands. All five could be in the game, each with its own trigger (see Which Ending). The first of each kind is the favorite, and those two belong together and would be built first: in one it is the player's turn and there is nothing left to move, and in the other it is Its turn.

**Normal, at the False Altar:**

1. **Your Move.** The doorways beyond the door turn out to be real. The view sinks through one for each world, each holding that world's boss as the player left it, with all its orange gone grey and still. The last opens on a single ring, with no arrow, altar or door, and nothing orange. The altars mutter "Your move", and after a while the globe comes back.
    * **For:** in Nim, whoever can't move has lost, but players may take it for peace. In the script YOUR and MOVE are both worth 17, so the line cancels to nothing.
    * **Against:** an empty room is a poor prize, so the way down has to carry it.
2. **The Coronation.** Four chevrons close around the cursor like a crown, and the altars' hungry hum starts to come from the player.
    * **For:** a false triumph, until players work out what the corners mean.
    * **Against:** the chevrons look like an altar's brackets, which may mean nothing else. Touch screens have no cursor. It also suggests that the altars eat.

**Secret, at the True Altar:**

1. **It Moves.** As above, until the altar fills. But the room is two halves, each the mirror of the other, so the player can empty the altar again by turning the twin of the arrow that moved. Then It has to move again. Both big runes count down together until they are rings and It has no arrows left. The altar's corners go out, leaving bare floor. The title comes back, K drops away, BABA cancels, and it reads NIM.
    * **The exchange:** each big rune looks at a ring, a dot, a diamond and a diamond with a dot, so both start as squares. It turns those arrows away from the biggest rune down, and the altar shows $*7$, $*1$, $*3$ and $*1$. Each time, only one of the twin rune's four arrows is right. That is arithmetic only: no room has been laid out.
    * **The clue to stay:** a painting of an open altar with five scratches, as in Cold Comfort. They light one by one while nobody touches anything, in about 25 seconds, and any touch puts them out. After the fifth, It waits for the next press, so that nobody misses it.
    * **Against:** grey arrows turn four times, not once, though still in one scene. And if players don't look for the twin, it fails, so one rough room has to test that first.
2. **Something There.** A loose arrow grows a head, and then so do all the others in the room, aimed at the same bare tile. The altar fills with what they see.
    * **For:** the best single scare, because a stub has always meant that nothing is there.
    * **Against:** It can never be pointed at. It also punishes players who have just won, and is an image more than an ending.
3. **The Other Chair.** Once It has lost, the player lays one grey arrow. It is there in First Light the next time a new game starts on that device. This could follow It Moves.
    * **For:** it answers whether players are let go. They aren't.
    * **Against:** First Light must keep one solution and stay as gentle, and the arrow would have to survive starting over, which is meant to erase everything.

#### Which Ending

If all five are in, something has to choose between them. What the player does should, as with every other secret:

| What chooses | Verdict |
|---|---|
| Chance | **No.** Nothing in the rules is random, and Nim is a game without luck. Players who got different endings would look for what they did differently, and there would be nothing to find |
| Playing again, against a clock | **For one ending, the false one.** New Game Plus reuses the rooms with a strict time limit, so it costs no new ones. Players choose to start it, so it may be mean. But it asks for speed, which no secret does, so what the game is really about must never be behind it. How many runs, or how hard, decides nothing |
| The sky: the moon, a solstice, an eclipse | **Only as decoration.** Waiting two weeks for a moon is a test of timing, which secrets never are, and changing the device's clock beats it. But the last ring in Your Move could stand in tonight's moon. No ending may depend on it |
| Things done, or left undone | **Yes, for the rest.** It is how every secret after the first world's is found |

**One trigger each:**

| Ending | Trigger | Wordless clue |
|---|---|---|
| Your Move | Go through the False Altar's door, or the True Altar's | None: it is what every door has taught |
| The Coronation | Go through the False Altar's door at the end of a New Game Plus run | None needed: it is where that run ends. A crown for beating the clock is the false triumph it was meant to be, and the joke is on whoever wanted more |
| It Moves | Solve the True Altar, then touch nothing | The painting with five scratches |
| Something There | At the True Altar, aim every loose arrow at the same bare tile, then touch nothing | A small empty altar painted on that tile, as in World 3. The player points first, and then It looks back, so it no longer punishes anyone for winning |
| The Other Chair | When It Moves is over, use the one orange ring left where the altar stood. Leaving by the globe instead means being let go | Orange is what you can use |

* **Left undone only within a room, never over a whole game.** An ending that is lost for good because of something in World 2 is mean to a player who never asked for it.
* **Your Move comes first,** so New Game Plus should open only once the player has seen it. Nobody should meet the joke before what it is about.
* **Every ending can be seen again,** and seeing one never shuts out another. The main save keeps which have been seen, so losing a New Game Plus run never takes one back.
* **New Game Plus leads nowhere else.** The True Altar can't be reached in a run.
* **If New Game Plus is dropped,** the Coronation can come from leaving a lone crown on the False Altar, with a painting to show it and a K to go in, as in Odd Couple.
* **The True Altar's room has to allow it:** it needs a board with every loose arrow on the same tile. It still has one solution.

**To decide:** whether all five are worth building, as each needs its own finale, and whether the game shows that an ending is still to be found.

#### The Altars' Lines *(planned)*

The first time through, the altars are a rude machine. The second time, they are somebody waiting for their turn, and slowly losing. Nothing says so outright.

These would replace the placeholders in `memory.lua`. Four of those stay, marked *kept*, and the other five move to What the Altars Notice.

| World | After room 5 | After room 10 | After the last |
|---|---|---|---|
| 1 | That took you long enough *(kept)* | We thought you would do that | Take it back if you like |
| 2 | Round and round and still here *(kept)* | You have been here before | We have all the time there is |
| 3 | We liked it where it was *(kept)* | We saw what you did there *(kept)* | Do not get comfortable there |
| 4 | There is nothing out there | Who told you about that | You were not meant to look |
| 5 | You used to be slower | We are only a little tired | After you |

Each ending has one of its own:

| Ending | Line |
|---|---|
| Your Move | Your move |
| The Coronation | Heavy is it not |
| It Moves | "Must we", when the hopping stops. At the end, nothing |
| Something There | We did ask you not to point |
| The Other Chair | It is still warm |

#### What the Altars Notice *(planned, not built)*

**The altars notice what the player does, and say so at the next door.** These are the game's achievements, and the scene is the trophy: nothing pops up, and nothing in the game says what there is to find. There are 45. Of these, 35 have a scene, five are the memories after each world's last room, and five are the endings.

**The scene** has no scope and no runes, or players would take them for coordinates:

1. The player goes through an open door. One second of dark follows.
2. An altar appears, alone on bare floor, with its door shut.
3. It mutters its line, letter by letter, as in a memory.
4. It does one thing: it slams its door, peeks out, shudders, dims its corners, or ignores the player.
5. The dark returns, and the next room opens. That takes 8 to 14 seconds, and any press after the first dark skips it.

**When it plays:**

* **Only at an open door,** the overworld's included, and never in the middle of a room.
* **Never before the first memory,** so that the altars' first words are a surprise.
* **One at a time, and never beside a memory.** The rest wait their turn, in the save.
* **Once each,** until the player starts over.
* **Never in New Game Plus.** Nothing done there counts, apart from The Coronation.
* **A store's trophy unlocks as the scene plays,** or it would pop up in the middle of a puzzle.

Lines marked † are placeholder memories today.

| The altars say | What sets it off | The altar |
|---|---|---|
| **Anywhere** | | |
| Adequate please keep moving † | Beat a room, from the sixth on, in the fewest turns it allows | Ignores |
| No need to be smug about it † | Do the same with a world's boss | Slams |
| Have you tried being cleverer † | Beat a room after resetting it ten times | Peeks |
| It goes round yes | Turn one arrow right round three times in a row | Ignores |
| We can forget it if you can | Undo 20 turns or more, back to the start of a room | Dims |
| It was open you know | Open a door, spoil it, then open it again | Slams |
| One of us is very hurt | In a room with several altars, have each one empty at some point before they all are | Dims |
| Mind where you point those | Aim every orange arrow at nothing, in a room with three or more | Shudders |
| **Coming and going** | | |
| Do wipe your feet | Visit the overworld for the first time | Peeks |
| Was it something we said | Leave three different rooms unfinished | Dims |
| It has not changed have you | Go back to a beaten room and beat it again | Ignores |
| Nobody asked you to | Enter any secret room | Slams |
| We will keep it warm | Leave a secret room unbeaten | Peeks |
| Who let you in | Beat Whos There | Shudders |
| **World 2** | | |
| Fine you may go round once more † | Take back a ripple that would never have ended | Dims |
| It will not end differently | Watch the same ripple forward and back three times | Ignores |
| Now look what you have done | Put every arrow back where it was, and leave the runes changed | Shudders |
| Yes you are very thorough | Beat both secret rooms | Slams |
| **World 3** | | |
| Kindly stop shoving things † | Bump one rune into another five times in a room | Shudders |
| It was fine until you came | Turn an arrow in If It Aint Broke, where they all start right | Slams |
| Stop looking under things | Beat all three secret rooms | Shudders |
| **The machine itself** | | |
| It is not that one either | Press undo five times with nothing to undo | Ignores |
| We were talking | Beat a room with the sound off. The scene is silent too | Slams |
| Are we boring you | Skip the altars three times | Peeks |
| We felt that | Hold the bomb for a second or more, and let go. The line cancels to nothing in the script, by luck | Shudders |
| Nobody likes a locksmith | Enter the testers' code | Slams |
| **Worlds still to be built** | | |
| We heard that from here | World 4: empty an altar while it is off the screen | Peeks |
| That was hidden for a reason | World 4: beat every secret room | Dims |
| Again but with feeling | World 5: turn the wheel that turning can't help, all the way round | Ignores |
| There are no more please go | World 5: beat every secret room | Dims |
| We used to have more teeth | World Nimbaba: beat all five rooms | Shudders |
| **Puzzle of the Day, if knocking stays** | | |
| You peeked | Open the door on the first knock | Slams |
| We heard you the first time | Knock a sixth time | Shudders |
| Do you not have a home | Beat seven daily rooms, on any days | Peeks |
| **Everything** | | |
| Please find another hobby | Earn all the others, except the daily ones, the testers' code and The Coronation | Slams |

**To keep the secrets safe:**

* **In a store, the line is both the title and the description,** in plain English. Steam lets players reveal hidden achievements, so hiding them isn't enough.
* **The game itself never shows a line in English.** There they are only ever in the script. Anyone who compares the two can crack it, and that is a fair way in.
* **None of them opens anything or chooses an ending.** Missing one never costs a player part of the game.
* **At the two final altars, only the endings count.** Otherwise a player who tries odd things there would be rewarded for the wrong one.

**Left out:**

* **Staying in a solved room,** which gives away It Moves.
* **Starting over.** It pays players to destroy their save, so letting go of the bomb is the joke instead.
* **Never undoing or resetting.** It can be lost for good, and it punishes experimenting.
* **Going fast, or catching a moment.** Only The Coronation asks for speed.
* **Following an endless ripple for many laps, or finding what a painting shows.** The first hands over Cold Comfort's secret. For the second, K already says so.
* **One for every room, a daily streak, a full moon, or a shelf to see them on.** A shelf would show how much is left to find.

**The main risk is the delay.** The line can come minutes after the deed, and then the joke is lost. So build three first: It was open you know, One of us is very hurt, and Kindly stop shoving things. Show testers each line in English, and ask what the altars meant. Another 23 need nothing that isn't in the game already, and the rest come with the worlds, the daily rooms and the endings they belong to.

**For whoever builds it:** this needs a file of its own, as `main.lua` is close to Lua's limits. It also needs a save for what has been said and what is waiting, and New Game Plus needs another, which makes six. Its recovery save can be part of that one. Starting over clears them all.
