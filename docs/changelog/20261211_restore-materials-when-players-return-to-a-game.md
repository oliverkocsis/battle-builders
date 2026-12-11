# Restore materials when players return to a game

## Original Request

From the V0.1 join codes and backpack recovery backlog group. The separately released uppercase join-code change is out of scope.

```md
## Restore materials when players return to a game

**Context**
Players should get their material backpack back when they return to a shared world. This covers materials ahead of the broader personal progression work in [BB-040](0088-first-playable-adventure.md#bb-040--implement-personal-rewards-in-shared-sessions).

**Requirements**

- Save material balances after confirmed changes and restore them when the player returns to the same world in the same browser profile. Cover returning from the menu, refreshing or reopening the browser, and joining again by code or invite link.
- Restore the balance after both collecting and spending materials so a return cannot refund a build or grant a pickup twice.
- Keep backpacks separate by world and browser profile. The invite grants access to the world, while the backpack belongs to the browser profile that earned it.

**Proposed approach**

- Start with a browser-local backpack save keyed by the world's stable identity so same-browser recovery needs only the existing invitation. A different browser profile or cleared site data starts with a fresh backpack. If cross-device recovery is needed later, consider server-side saves protected by a private sign-in or recovery credential.
```

## Implementation Plan

- Restore materials from a versioned browser-local record keyed by the stable world invite, using the same successful admission path for menu resume, codes, and links.
- Persist an action intent before sending it, then replace the saved balance and clear the intent together after confirmation. Reuse the relay's existing reconnect receipt to reconcile an interrupted action.
- Verify collection, spending, same-profile recovery, isolation, and interrupted actions. Do not change the invite flow or store backpacks on the relay.

## Development Updates

- 2026-12-11: User approved starting backpack recovery in the current checkout.
- 2026-12-11: User accepted the browser-local design after reviewing its trust model and authorized the Web release.

## Technical Decisions

- The saved record is local to the browser profile and keyed by the stable world invite, not the reusable short join code. It contains material totals and at most one action awaiting confirmation. Coins, accounts, and cross-device saves are out of scope.
- The browser reuses a private relay ticket after reload. The relay protocol is unchanged, and the invite does not contain the ticket or backpack. Web Locks serialize access between tabs where supported; a second same-profile tab joining the same world takes over that connection.
- Interrupted actions reconcile against the relay's existing bounded reconnect receipts. Once a balance has been written, it no longer needs a relay receipt to be restored.

## Validation

- Godot 4.7.2 built the Web export. The headless gameplay smoke test passed, including restoration of multiple material stacks, exact-once pickup and build settlement, and discarding an unconfirmed refund.
- The relay and account-free multiplayer tests passed with localhost socket access. The initial sandboxed integration attempt could not open a local test socket.
- In local Chromium against the real relay, collected two wood, spent one on a floor, and recovered one wood via the menu, refresh, rejoining with an invite, and rejoining with the typed code after visiting a different world. The different world and a separate browser context started empty. Closing the game page and opening the invite in a fresh tab in the same profile also restored the backpack.
- A simulated browser interruption held back the relay's build acknowledgement. Refreshing then recovered the accepted build's cost from the receipt, without charging again. A second same-profile tab took over the existing world and kept the same balance.
- A separate headless Chrome process restarted with the same temporary profile, retained a one-wood test checkpoint and the same relay ticket, and displayed one wood after joining. The first restart harness attempt timed out waiting for the join; a longer initialization wait fixed the test.
- A physical tablet was not tested.
- Release-candidate verification reran the gameplay smoke test and both multiplayer suites successfully after synchronizing the documentation.

## Release

- Date: 2026-12-11
- Version or release reference: commit `844cef4775b41d87b569996cf0d3d4da4f5d46d8`
- [GitHub Pages run 48803309014](https://github.com/oliverkocsis/battle-builders/actions/runs/48803309014) passed the Web export and automated tests and published the game. The existing production relay was unchanged.
- In an isolated Chromium profile on [the live site](https://battlebuilders.nl/), created a world, collected one wood, refreshed, and resumed the same world. The HUD still showed one wood, with no pending action and no browser console errors.
