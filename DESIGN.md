# Nimbaba - deterministic, turn-based puzzle game with the **Babacore** aesthetic

Here is a concrete blueprint for the game's visual language, core mechanics, progression architecture, and a worked puzzle sketch.

---

### Guiding Principle: No Text, Discovered Rules

The game never explains itself in words. It should feel a little cryptic at first, and players work out the rules by experimenting. We guide them gently, through **progressive disclosure**:

* **No words, ever:** no tutorials, hints, labels or numerals. If a room needs a caption, redesign the room. The one exception is a small box of control glyphs (keycaps such as Q and E, and mouse buttons) shown briefly when the game starts, and again when the player presses a key that does nothing. It has letters on keys, but no words. Buttons with the same glyphs sit in the margins, for fingers and mice, dim until a mouse points at them. Touch screens have only those, with one more to choose which way a tap turns.
* **Names nobody can read:** each room shows its name in Nimbaba, an invented script: large as it opens, then small in a corner, for anyone who wants to work on it. It is a real cipher, never explained: every letter always looks the same, and its strokes add up to its number in the alphabet, just as runes are built from layers. A name can be a hint for anyone who cracks it. The way in is the first thing the game shows: the word "Nimbaba", which is the game's name and the script's, written in itself.
* **A number anyone can read:** tally marks beside the name count the rooms, so that players can say where they are.
* **Cryptic, not opaque:** players may not know *why* something happened, but they should always see *that* it happened. Every action that changes a rune shows the change, and a win is unmistakable.
* **Hard is fine, mean is not:**
  * **Rooms may be hard, but never mean.** They don't set out to humiliate, and they don't spring a scary new thing on players without an easy meeting first. A player who panics has stopped thinking.
  * **Every room is fair.** One solution, no guessing, and only rules that players have met.
* **One new idea per room:** each room starts from something familiar and adds a single unknown.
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

Chunky, high-contrast, slightly wobbling 2–3 frame pixel-art glyphs on a stark black background—fits a deterministic nimber puzzle like a glove. 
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

**Loose arrows.** An arrow that hits nothing isn't counted at all, which is not the same as pointing at a $*0$. So it is a stub with no head, and it stays orange when its rune is pointed at. Drawn as a short arrow, it had its own designer thinking it pointed at a $*0$. That it can be *useful* is still for Loose End to teach.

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

**The first version** is only a way between the worlds: a small room that is already solved, with an open altar for each. What feeds an altar shows what its world is about: two runes that match, and a loop at rest. Tally marks show the room it leads to. Nothing is locked yet.

* **R leads there, once there is nothing left to reset.** So it is two presses away at most, and the picture changes from a rewind sign to a globe. The first press can be undone after coming back, because each world keeps its room as it was left.
* **Not in the first room,** until a player has got past it. Someone still working out what the keys do shouldn't end up in another world.

#### The First World

Seven rooms introduce the rules. The rest add no new ones: they reinforce what players know, mildly subvert it, and slowly get harder. Players should come out of the first seven *thinking* they understand. The boss then shows them a rune they have never seen, made by the rule they already know.

| Room | Idea |
|---|---|
| 1. First Light | Turn a pivot; matching runes cancel |
| 2. Second Light | Ring and dot make a diamond |
| 3. Two Doors | Every altar must be emptied, and the unfinished side can be the left one. Two altars early, and easy, because the first player to meet them in Tug of War panicked |
| 4. Twin Echoes | All three make a diamond with a dot |
| 5. Hollow | With no ring to point at, a rune is a ring itself, whatever else it points at. The altar wants nothing left, not the biggest rune. A first chain, one step long |
| 6. Relay | Build one rune to make another, through a longer chain |
| 7. Loose End | Aiming at nothing is useful |
| 8. Domino | One turn sets off a chain reaction |
| 9. Tug of War | Two altars share runes, so fixing one can break the other |
| 10. Breather | A simpler chain, set off by aiming at nothing |
| 11. The Long Way Round | Aiming at nothing is now the tempting wrong answer: the ring has to come from pointing at a dot, as in Hollow |
| 12. Tangle | Crossing lines, with one rune feeding both parts of the answer |
| 13. Copycat | Two altars, and the solved example is now part of the puzzle: copying it never works |
| 14. Staircase | Three altars, needing a dot, a diamond and both. The runes built for the lower ones help to build the higher ones |
| 15. Knock | The boss: the first square |

The boss used to be The Real Test, everything at once with seven pivots. But its first player found that Knock felt like a boss and The Real Test didn't. A new rune is a bigger event than a bigger room.

#### The Four Worlds

The plan is four worlds of 15 rooms, three full bundles of tally marks each: this one, and one for each twist in section 5. 15 is a limit to aim under, not a number to fill.

A new rule need not carry a world alone. As a rough guide, a third of the rooms teach the new rule, a third turn an old habit into a mistake, and a third mix the two, up to a boss.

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
* **Time is not undo.** Undo and redo are for changing your mind, so they take back a whole turn, as in the first world. The arrow that turned flashes with the runes that changed, all at once, and it sounds like a turn and not like a step. Redo brings back the ripple where the player had got to.
* **Only those keys and buttons move time,** so a click to look at something never does.
* **One turn at a time.** No pivot turns until the ripple is over, so until then they are all grey and hold still, or the game would seem to have frozen. Trying to turn one shows the controls.
* **Orange is what you can use now.** During a ripple it moves from the pivots to the step buttons. Forward also blinks with the pulses until the first step is taken, and no longer: some ripples never end, and it must not urge players on for ever.
* **The altar answers last,** and the door opens only once everything is at rest.
* **A waiting pulse tugs,** twice a second, towards the rune it will change. Whatever can change jiggles and whatever can't holds still, so a pulse about to change something must look alive. It rests for a moment after each step, so that the flash is seen first.
* **Only the newest step is white.** Older flashes end when the next step lands, or a rune would still show what it used to be.

**Every new kind of loop gets a grey example first,** at rest, beside the one to solve, as in First Light.

| Room | Idea |
|---|---|
| 1. What Goes Around | The ripple comes back to the rune that began it, once, and stops |
| 2. There and Back Again | A loop remembers. One pivot, turned away and back: every arrow is where it was, but not every rune |
| 3. Staring Contest | Closing a loop yourself. Of two runes that look at each other, only one can be the dot |
| 4. Who Blinked | The loop is a step now, not the end: its dot builds a diamond next door |
| 5. Here We Go Again | A loop that never comes to rest, unless it is cut before its ring is taken away |
| 6. Cold Comfort | The ring a loop needs has to be made, by looking at a dot, as in Hollow |
| 7. Round Table | A loop of three, where the rune with the way out is the diamond. The wrong way out has to be closed, but not first |
| 8. Odd Couple | Both runes of a loop feed the altar, so they have to differ in the right way |
| 9. Mind the Gap | Two loops share a rune. The right arrows can rest with the wrong runes |
| 10. Double Booked | A rune builds on its own loop, and the ready-made dot is a trap |
| 11. Thin Air | No example of what to build, and a rune has to become a dot before its loop closes |
| 12. Echo Chamber | The arrow is right from the start and the runes aren't: send it away and bring it back |
| 13. Inside Job | Almost everything starts right. The way out is to break it, so that it rebuilds itself the other way round |

**What came before.** Ten of these rooms were first built on a rule of their own: runes that look at each other and match *jam*, and never cancel. The whole loop was worked out at once, and only the answer was shown. Testers could not tell what a turn would do, or afterwards what it had done. Glints, delays, a slower ripple and broken arrows each explained it a little more, and none of them helped. The rule was at fault, because no player could work it out one rune at a time. Without it three of the ten still had one solution. The other seven had several or no calm start, and were changed.

#### Checking a Room

Every new room answers these before it goes in:

| Check | Question |
|---|---|
| State space | How many pivots, and how many settings in all? (Three per pivot, multiplied together) |
| One solution | Is there exactly one, and does every pivot matter? |
| Deduction path | Can a player work out what each altar needs from what it shows, without turning anything? |
| Tempting wrong answer | What will players try first, and does its failure teach them something? |
| Failure legibility | Does a wrong altar show exactly what is left over, or does it only look locked? |
| Brute-force resistance | How many presses does a player who isn't thinking need? |
| One new idea | What does it teach or subvert that the room before didn't? |
| Ready for it | Does it need any idea that no earlier room has taught? Relay did, and was the hardest room for its first player until Hollow came before it |
| Clean layout | Do any lines overlap, cut through an altar or hide an arrowhead? Does anything cross the name and tally, whichever way the pivots point? |
| Audio tell *(a bonus: the game must work muted)* | Can you hear a ripple apart from an altar that isn't empty? |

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

### 5. Late-Game World Twists (Keeping It Fresh)

Once players master $\text{mex}$ and $\oplus$, each new world introduces a single pure-logic twist without adding clutter:

1. **Loopy / Reversible Bridges (Draughts / Nim-Strings):** Introducing bidirectional edges creates cycles where a ripple can come back round, rest in more than one way, or never rest at all (see The Second World).
2. **Misère Inverters:** A corrupted floor tile that flips the Altar's lock condition—instead of cancelling everything to $*0$, every sub-graph must resolve to pure $*1$s (`Dots`) in parity.
3. **Nim-Multiplication ($\otimes$) Prisms:** Two beams passing through a prism fuse non-linearly ($*2 \otimes *2 = *3$, visually turning two `Diamonds` into a `Dot + Diamond`), opening up finite-field arithmetic puzzles.

**Two more pivots to consider.** Neither belongs to a world yet, and neither is needed for $*4$, which takes four arrows out: Knock has one. They are separate mechanics:

* **Diagonal-only pivots** turn in the same way, set at 45°. A new *shape*, with as much choice as before: three ways each, so six make 729 settings. They reach places straight ones can't, and must look different at a glance.
* **Eight-way pivots** are more *choice*: seven ways each, so six would make 117,649 settings. They suit small rooms with one or two of them, where the question is which of many targets to pick. $*8$ takes eight arrows out, so it may want them.

Fixed arrows can already run diagonally.

---

### 6. Soundscape: an Occult Oscilloscope

The board sounds like a subterranean machine waking up in the dark. Every sound is **tactile, slightly uneasy and rule-bound**:

* **Never a reward:** no fanfares, scales or friendly dings. A win satisfies an ancient equation. A solved room may sound content, but that is how the machine is now, not applause: it lasts as long as the room stays solved.
* **Never a hint:** sound repeats what the screen already shows. It never points at an answer.
* **Never needed:** the game is fully playable muted. No spoken words, either.

| When | Sound |
|---|---|
| Always | A faint drone: the room is powered on. There are six, from mains hum to air in a shaft, shuffled. Each plays for a minute or two, then slowly gives way to the next |
| The cursor moves | A dry relay click |
| A pivot turns, or the room resets | A heavier solenoid clack |
| The cursor or pointer lands on a rune | One texture per layer, stacked: $*1$ static pop, $*2$ hollow wooden knock, $*4$ gritty square-wave buzz, $*8$ wavering shortwave whistle |
| The rune is $*0$ | Dead air: even the drone cuts out for a moment |
| That rune can change | Its texture bounces a few times, like the bus. After a $*0$, only the bounces are heard |
| That rune is fixed | It is cut short, with no bounces |
| The $\text{mex}$ ripple | A tick per step, climbing in detuned whole tones and speeding up. Where the player takes the steps, every tick is the same |
| Layers cancel at the altar | An implosive *thwip* |
| The altar reaches $*0$ | Silence, then a deep clunk as the door unlatches. The drone drops an octave |
| A rune hops in a solved room | A soft, round thump, on two pitches in turn. It quietens over some seconds, for players who stay to think |
| Redo | The same clack as a turn |
| Undo | The start of the last sound, backwards, with a tape squeak |
| The altar still holds layers (the "bouncy network") | A quiet comb-filtered hum with a voice for each layer left over. Each has its own pitch, and bounces with that layer's own texture: static for $*1$, wooden knocks for $*2$. The bounces are muffled, so that a rune being pointed at stands out. They never fall into a rhythm, and the hum swells and sinks, because anything that repeats exactly becomes maddening while a player thinks. If two altars hold the same layer, its voice runs higher and faster |

The bouncy network follows the altar because the game has no traps to warn about, and a "one move from solved" signal would leak answers.

**Later:** vowel-like murmurs when a rule resolves, cold numbers-station bells, rice-diode ticks (brittle *zip-pop* bursts), and a three-pulse sonar ping from unsolved Tier-3 doors in the hub.
