# Phase 6 — Multiplayer infrastructure: real sessions

Right now there is exactly one shared session: every connected player joins
the same game automatically, and the relay server (BB-032) only forwards
network traffic — it has no game state of its own. BB-034 and BB-035 worked
around that by having clients agree among themselves on who decides shared
terrain and resource state, which works but has a disclosed edge case (see
the [BB-034/035/041 release record](../changelog/20261205_bb-034-035-041-shared-terrain-and-resources.md)) and leaves every client trusted to
police itself — nothing stops a modified client from skipping material
costs or granting itself extra resources. The two stories below replace
that with a real server and let more than one group play at once.

## Make the relay server authoritative

**Context**
The relay currently loads no game scene and can't run any logic of its
own — BB-034/BB-035 had to invent a client-side "whichever connected peer
has the lowest id decides" rule instead of one trusted referee, which can
occasionally pick a player whose own information is out of date. A server
that actually runs the game's shared-state logic removes that workaround
entirely and stops any client from being able to cheat on costs or
collection.

**Requirements**
- The relay server loads the terrain and resource logic itself and becomes
  the one source of truth for both.
- Clients send requests ("I want to build here", "I want to collect from
  this object") instead of deciding the outcome themselves and announcing
  it; the server validates and applies them.
- Each player's own inventory stays only on their own client, never
  server-held — personal progression is explicitly not shared state (see
  BB-040).
- Remove `TerrainSync`'s and `Collectable`'s client-side "lowest peer id"
  arbitration once the server can answer directly.
- Existing gameplay (BB-032 through BB-035) behaves identically to
  players; this is an internal architecture change, not a visible new
  feature.
- Depends on BB-034 and BB-035 (already built); replaces their client-side
  arbitration, not their request/response shape.

## Let players create or join a specific game

**Context**
Every connected player currently shares one global session, so the game
can't support more than one group playing at the same time, and there is
no way to choose who you play with. The designers wanted a code, or a list
of open games to pick from.

**Requirements**
- Starting the game offers "start a new game" (gets a shareable code) or
  "join a game" (enter a code, or pick one from a short list of currently
  open games).
- The server (see above) keeps each game's terrain and resources
  completely separate from every other game running at the same time.
- A sensible maximum number of players per game, with a clear message if
  a game is full.
- Joining with no code still works for the common case of a small group of
  friends who all just want to play together, so this adds a choice
  rather than a required extra step.
- Depends on the server being authoritative (above) — each game needs its
  own independently-tracked state, which only a server can keep straight.
