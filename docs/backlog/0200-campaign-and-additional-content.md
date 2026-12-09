# Phase 3 — Campaign and additional content

Introduce the remaining four adventure regions (Wild Forest, Abandoned City, Deep Caves, Stone Mountains), each with a new mechanic and boss — see the [regions table](../PRODUCT-VISION.md#the-regions).

## World map

**Context**
Players need to see and choose between unlocked and locked regions.

**Requirements**
- Display unlocked and locked regions; select one to travel to.

## Region progression

**Context**
The campaign unlocks regions by defeating bosses, not by purchase.

**Requirements**
- Unlock a new region only after defeating the preceding region's boss.

## New materials

**Context**
Later regions introduce iron, mechanical parts and crystals, per the [regions table](../PRODUCT-VISION.md#the-regions).

**Requirements**
- Introduce iron, mechanical parts and crystals, each tied to their region.

## Enemy variety

**Context**
Repeating the slime everywhere would make later regions feel the same as the first.

**Requirements**
- Introduce enemies with different combat behaviors per region.

## Boss framework

**Context**
Four more bosses are coming; boss logic should be reusable rather than bespoke per boss.

**Requirements**
- Support multi-stage boss logic reusable across bosses.

## Additional bosses

**Context**
Per the [regions table](../PRODUCT-VISION.md#the-regions): the Walking Tree Monster, the Scrap Robot and the Crystal Monster.

**Requirements**
- Implement the Tree Monster, Scrap Robot and Crystal Monster bosses.

## Stone Bear

**Context**
The Stone Bear is the signature final boss of the five-region campaign, explicitly requested by the designers.

**Requirements**
- Implement the final campaign boss with its described attacks (ground stomp, stone charge, rock throw, summon rocklings, crystal shield) and three health-based stages.

## Additional recipes

**Context**
New materials from later regions need crafting uses.

**Requirements**
- Expand construction and equipment recipes to use the new materials.
