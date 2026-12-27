# Resolution of the review and test findings

Sources: `docs/review/powers.md`, `docs/review/locks.md`, `docs/review/weights-uri.md`, and `// FINDING:`
lines under `test/`. There are no such lines and no skipped tests. `locks.md` and `weights-uri.md` report
no finding. All eight findings of `powers.md` reproduce. POW-2 has two causes, so it has two rows.

Every test named below is in `test/regress/PowersRegress.t.sol`.

| Id | Severity | Finding | Verdict | Reason | Test |
|---|---|---|---|---|---|
| POW-1 | medium | One guardian and a leftover approval can undo or delay a corrected recovery | fixed | Scheduling a recovery now uses up every approval given so far, so replacing it takes two approvals given after it. `cancelRecovery` also accepts a scheduled recovery with no approval standing. | `test_POW1_Fixed_OneGuardianCannotUndoOrDelayACorrection`, `test_POW1_Fixed_LateThirdApprovalIsUsedUpToo`, `test_POW1_Fixed_TwoFreshApprovalsStillReplace`, `test_POW1_Fixed_ScheduledRecoveryWithNoApprovalCanBeCancelled`, `testFuzz_POW1_Fixed_EveryScheduleHasTwoFreshApprovals` |
| POW-2 (transfer) | medium | A DID follows the badge to a buyer, and its previous holder cannot bind it again | fixed | A transfer to another wallet clears the DID and frees it. A self-transfer and a recovery keep it. | `test_POW2_Fixed_TransferEndsTheBindingAndFreesTheDid`, `test_POW2_Kept_DidStaysOnSelfTransferAndRecovery` |
| POW-2 (squatting) | medium | Anyone can claim or front-run a DID they do not control | kept as designed | **Still open to abuse.** One badge per DID is a design rule, and proof of control would need a trusted verifier, a privileged power this contract must not have. DESIGN.md now says that a consumer must check that the DID's document names `ownerOf(tokenId)`. | `test_POW2_Kept_FirstClaimOfADidWins` |
| POW-3 | low | One wallet can take all of cohort 1 and of cohort 3 | kept as designed | The spec asks for an open public mint and sets no wallet limit. A limit would be an invented number, and many wallets get round it. DESIGN.md says that weights do not count people. | `test_POW3_Kept_OneWalletCanTakeCohort1`, `test_POW3_Kept_OneWalletCanMintManyBridgeBadges` |
| POW-4 | low | With the mock hook, one actor can take cohort 2 through throwaway contracts | kept as designed | The brief binds the Sepolia deployment to the mock, which qualifies anyone. One mint an address holds. DESIGN.md says the cohort proves nothing there. | `test_POW4_Kept_MockHookQualifiesThrowawayContracts` |
| POW-5 | low | Recovery moves an `EXTERNAL_LOCKED` badge without asking the anchor | kept as designed | The spec requires recovery to preserve the lock state, so locked badges must be recoverable. The badge stays locked to the same anchor. DESIGN.md and the NatSpec of `lockToExternalBadge` now warn anchor writers. | `test_POW5_Kept_RecoveryMovesAnExternallyLockedBadgeStillLocked` |
| POW-6 | low | An approval sent before a cancel but mined after it counts in the new epoch | kept as designed | The fix is an epoch argument, which changes the function's signature. A late approval is still one of two, and the wallet can cancel again. Now stated in DESIGN.md. | `test_POW6_Kept_ApprovalMinedAfterACancelIsOneOfTwo` |
| POW-7 | low | A scheduled recovery never expires and covers later badges | kept as designed | An expiry is a time limit nobody specified. The wallet can cancel at any time. DESIGN.md now says that later badges are covered. | `test_POW7_Kept_NoExpiryButTheWalletCanCancelAtAnyTime` |
| POW-8 | info | Guardians can be replaced but not removed | kept as designed | The design asks for three distinct, nonzero guardians. A wallet can replace them with addresses of its own. | `test_POW8_Kept_GuardiansCanBeReplacedNotRemoved` |

The five `test_POW1_Fixed` and `testFuzz_POW1_Fixed` tests and the `test_POW2_Fixed` test fail on the source
before the fixes and pass after them.

## Existing tests changed

Three older tests asserted the behaviour that was fixed:

- `test/unit/GuildCaspr12K.t.sol`: the test that replaces a scheduled recovery now needs a second fresh
  approval, and `test_UnlockedBadgeTradesFreely` expects the DID to be cleared.
- `test/mint/Mint.t.sol`: `testOnlyCurrentOwnerMayRebindEvenWithApproval` expects the DID to be cleared.

## Size

`GuildCaspr12K` runtime: 18,324 bytes with solc 0.8.26, 6,252 under the 24,576 limit (17,468 before).
No privileged power, upgrade path or payable function was added, and no binding number changed.

## Commands

| Command | Passed | Failed |
|---|---:|---:|
| `test -s docs/review/RESOLUTION.md && forge test` | 230 | 0 |
| `forge test --match-path 'test/regress/*'` on a copy with the source before the fixes | 9 | 6, as expected |
| `forge fmt --check` | exit 0 | |
| `forge build` | exit 0, with lint warnings | |

Left undone: nothing that the brief asks to fix. DID squatting (POW-2) stays open to abuse as described above.
