# Final review: GuildCaspr12K

Second independent review of the hardened contract (commit `04f6f48`) against section 4 of the public
spec, `README.md`, `docs/DESIGN.md` and every row of `docs/review/RESOLUTION.md`. No code was changed.
No critical or high finding. No row is disputed.

## Resolution rows

| Id | Verdict in RESOLUTION.md | This review | Notes |
|---|---|---|---|
| POW-1 | fixed | **confirmed** | Scheduling deletes the approvals of all three guardians (`src/GuildCaspr12K.sol:291-294`). Guardians cannot change within an epoch, so no older approval survives. `cancelRecovery` accepts a scheduled recovery with no approval standing (`:300-308`). Approvals that repeat the scheduled wallet after scheduling are not used up, but they only support the current target, and a replacement deletes them. No new problem found. |
| POW-2 (transfer) | fixed | **confirmed** | `_update` clears both DID mappings when the owner changes (`:453-462`), before the receiver callback of `safeTransferFrom`. Self-transfer keeps the DID. Recovery keeps it by design, which leaves the narrow case in FIN-1. |
| POW-2 (squatting) | kept as designed | **confirmed**, still open to abuse | The spec asks for an opt-in DID bridge and no proof of control, and DESIGN.md tells consumers to check the DID document against `ownerOf`. One point on the reason given: a verifier is not the only remedy, since non-exclusive bindings would also stop squatting. That would give up the one-badge-per-DID rule, which is a design choice. |
| POW-3 | kept as designed | **confirmed** | The spec says "open public mint, buy, collect" and sets no wallet limit. |
| POW-4 | kept as designed | **confirmed** | The Sepolia binding requires the mock hook, which qualifies any wallet. Cohort 2 proves nothing on this deployment. |
| POW-5 | kept as designed | **confirmed** | The spec says recovery preserves the lock state. The badge stays locked to the same anchor, and anchor writers are warned. |
| POW-6 | kept as designed | **confirmed**, with FIN-2 | No signature is bound by the spec. The wallet can cancel again within the 2 days. The reason understates the case of two pending approvals. |
| POW-7 | kept as designed | **confirmed** | The spec sets no expiry. The wallet can cancel at any time. |
| POW-8 | kept as designed | **confirmed** | The spec gives `setGuardians(address[3])`. Guardians can be replaced. |

The claim that six tests fail before the fixes and pass after them is true: `test/regress/PowersRegress.t.sol`
run against the source of `3917a05` gave 9 passed, 6 failed (the five POW-1 tests and the POW-2 transfer
test). The harden commit added no payable function or privileged power and changed no binding number.

## New findings

Open by severity: critical 0, high 0, medium 0, low 1, info 2.

### FIN-1 (low): a DID moved by guardians stays out of the previous holder's reach

- **Where:** `src/GuildCaspr12K.sol:326` (`executeBadgeRecovery` calls `super._update`, which skips the DID clearing).
- **Failing input:** `alice` calls `mintAtprotoBridge(did)` and `setGuardians`. Two guardians approve `x`. After 2 days `x` calls `executeBadgeRecovery(alice, [id])`. `alice` then calls `mintAtprotoBridge(did)`.
- **Expected:** if `x` is not `alice`'s own new wallet (colluding guardians), `alice` can bind `alice`'s DID again.
- **Actual:** `DidInUse(id)`. Only `x` can free the DID.
- **Note:** DESIGN.md states that recovery keeps the DID, and it is right for an honest recovery. It needs two trusted guardians and an uncancelled 2 days. No change is needed for Sepolia. Consumers must already check the DID document.

### FIN-2 (info): two approvals pending across a cancel schedule a recovery in the new epoch

- **Where:** `src/GuildCaspr12K.sol:269-297`, `docs/DESIGN.md:80`, the POW-6 row of RESOLUTION.md.
- **Failing input:** guardians 1 and 2 send approvals of `x`, the wallet's `cancelRecovery()` is mined first, then both approvals are mined.
- **Expected:** from "It is still one approval of two", that a cancelled attempt cannot complete from transactions sent before the cancel.
- **Actual:** `recoveryOf(wallet)` shows `x` with a fresh 2 days. The wallet must cancel again.

### FIN-3 (info): README is out of date

- **Where:** `README.md:4`.
- **Failing input:** read the introduction.
- **Expected:** a description of the repository as it is.
- **Actual:** it says "The token contract and its deploy script are not here yet". Both are.

FIN-1 and FIN-2 were reproduced with temporary tests in `test/scratch/`, which are not submitted.

## Suite

| Command | Passed | Failed | Skipped |
|---|---:|---:|---:|
| `forge test --fuzz-seed 271828 --fuzz-runs 2000` | 230 | 0 | 0 |
| `forge test --fuzz-seed 3141592653 --fuzz-runs 2000` | 230 | 0 | 0 |

Invariant tests ran at the `foundry.toml` settings (64 runs, depth 64), which `--fuzz-runs` does not change.

## Other commands

| Command | Result |
|---|---|
| `forge fmt --check` | exit 0 |
| `forge build --sizes --force` (solc 0.8.30, forge 1.9.0) | compiled, with lint notes |
| `forge test --match-contract '^ProbeTest$'` (scratch: FIN-1, FIN-2, repeated approvals) | 3 passed, 0 failed |
| `forge test --root test/scratch/pre` (regression tests on the pre-fix source) | 9 passed, 6 failed, as expected |

## Size

| Contract | Runtime (bytes) | Initcode (bytes) | Runtime margin |
|---|---:|---:|---:|
| `GuildCaspr12K` | 18,324 | 19,299 | 6,252 |

## Limits

No deployment or live-chain check was made. Slither and other static analysers were not run. The nine
face coordinates were not compared again with the published JSON; `docs/review/weights-uri.md` covers that,
and the face tests passed in both runs.

VERDICT: pass
