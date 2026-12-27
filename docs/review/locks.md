# Lock behavior at a88e80b

**no finding** in the existing functional checks. This report covers documented behavior and regression results only. The independent adversarial review remains open.

## State transitions

Source references are to `src/GuildCaspr12K.sol` lines 216–245, 341–350 and 450–486. H and E denote HOLDER_BADGE and EXTERNAL_LOCKED. U denotes UNLOCKED.

| Action | Transition | ERC-5192 event | locked after | Locked count change |
|---|---|---|---|---|
| Mint | new → U | Unlocked | false | 0 |
| lockAsBadge | U → H | Locked | true | +1 |
| unlockFromBadge | H → U | Unlocked | false | −1 |
| lockToExternalBadge | U → E | Locked | true | +1 |
| unlockFromExternalBadge with consent | E → U | Unlocked | false | −1 |
| Recovery | unchanged | none | unchanged | 0 |

Only the owner can change the lock. Switching lock types requires an unlock first. Both helpers emit MetadataUpdate and unlocking clears the anchor. External locking also emits ExternalAnchorSet. The holder unlock has no fee or timer.

Under `docs/DESIGN.md` lines 45–52, external consent can be withheld permanently. Recovery preserves that condition. The read-only call passes the collection, token ID and current caller. Static execution disallows state writes. The call site specifies no separate gas budget. Read-only execution still consumes gas. No gas bound was measured.

## Passing regression coverage

Line references below are to `test/unit/GuildCaspr12K.t.sol`.

- Lines 384–407 exercise twelve combinations of two locks, owner or previously approved operator, and transferFrom or either safeTransferFrom overload. All expect BadgeLocked. The shared update check at contract lines 444–447 precedes the inherited ownership update regardless of token approval. Locking itself leaves approvals intact.
- Lines 338–350 confirm that an approved address can move an unlocked bridge token and that its DID and label persist.
- Lines 351–509 cover owner restrictions, both lock types, repeated locking and unlock decisions. Lines 629–667 cover cancellation and guardian replacement invalidating previous votes.
- Lines 668–701 recover three tokens after two days. The recipient receives all three, the epoch advances, token approval clears, and states, anchor and both cohort counts match expectations. The recipient can unlock H. Contract lines 307–323 read the current epoch, advance it and use the inherited ownership update directly. DID and label remain keyed by token ID by inspection. This recovery test does not assert either field.

## Checks and limits

| Command | Passed | Failed |
|---|---:|---:|
| `forge fmt --check` | 1 | 0 |
| `forge build --offline` | 1 | 0 |
| `forge test --offline` | 62 | 0 |
| `test -s docs/review/locks.md` | 1 | 0 |

Three suites ran with zero skips. Build output included lint warnings. No new scratch proofs were run. Independent adversarial testing, including gas behavior and cross-epoch replay, remains undone. These results do not establish security clearance.
