# V0.1 — Join codes and backpack recovery

## Display join codes in uppercase as players type

**Context**
Players should see the code in the same format as the code they received.

**Requirements**

- On the join screen, display letters in uppercase as the player types or pastes into either code field. Keep the two groups of three and accept a pasted full code with or without the hyphen.

## Restore materials when players return to a game

**Context**
Players should get their material backpack back when they return to a shared world. This covers materials ahead of the broader personal progression work in [BB-040](0088-first-playable-adventure.md#bb-040--implement-personal-rewards-in-shared-sessions).

**Requirements**

- Save material balances after confirmed changes and restore them when the player returns to the same world in the same browser profile. Cover returning from the menu, refreshing or reopening the browser, and joining again by code or invite link.
- Restore the balance after both collecting and spending materials so a return cannot refund a build or grant a pickup twice.
- Keep backpacks separate by world and browser profile. The invite grants access to the world, while the backpack belongs to the browser profile that earned it.

**Proposed approach**

- Start with a browser-local backpack save keyed by the world's stable identity so same-browser recovery needs only the existing invitation. A different browser profile or cleared site data starts with a fresh backpack. If cross-device recovery is needed later, consider server-side saves protected by a private sign-in or recovery credential.
