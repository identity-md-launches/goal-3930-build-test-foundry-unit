# GuildCaspr12K weights and metadata review

**no finding**

Critical 0 · high 0 · medium 0 · low 0 · info 0. No failing input or defect reproduction to quote.

Reviewed commit `a88e80bcec8a2ed701f72e6e5f5bd59b298b5360` against [Deliverable C, section 4](https://pds.ein.place/drop/launch-20261223/game-board-scoring-hook-spec.md), README and DESIGN. Line references below refer to `src/GuildCaspr12K.sol` unless specified.

## Counts and weights

For each cohort the counter equals the number of existing tokens in either locked state. The invariant starts at zero.

- All four mints use fresh sequential IDs with default unlocked state (163–188, 450–458). A failed mint or DID binding rolls back. There is no burn or cohort reassignment.
- Both lock entries require ownership and unlocked state through the same helper (216–234, 469–478). Each increments once. Each unlock requires ownership and its specific state, then clears the anchor and decrements once (221–245, 480–487). The external permission check is a view call before mutation. Refusal or revert leaves counts intact.
- Ordinary transfers require unlocked state (444–448). Receiver callbacks can use only the same guarded state transitions. Recovery changes ownership via the parent update (307–322), preserving cohort, state and count even for mixed batches. Failure rolls back the batch. Approvals, guardian changes, labels and DID updates leave these fields alone.

At 359–370 nonexistent IDs revert and unlocked tokens return zero before division. A locked token contributes itself to its denominator. Cohort 0 uses its own count, while cohorts 1–3 sum all three counts. For budget B = 200 or 9800 times 10^14 and positive count n, the aggregate is n × floor(B/n) = B − (B mod n). Thus at most n−1 units remain unallocated and totals cannot exceed 2e16 and 98e16 respectively. Empty buckets allocate zero. Counts are bounded by 3,000 and 9,000 and all intermediates fit uint256.

## Compiled views and interfaces

All 15 requested entries are view functions. Section 4 lists inputs and leaves most outputs implicit. The compiled outputs agree with the documented semantics. Cohort and LockState encode as uint8.

| Signature | Return |
|---|---|
| COHORT_CAP() | uint256 |
| IMD_BUCKET_BPS() | uint256 |
| CORE_BUCKET_BPS() | uint256 |
| totalSupply() | uint256 |
| cohortMinted(uint8) | uint256 |
| cohortLockedCount(uint8) | uint256 |
| ownerOf(uint256) | address |
| cohortOf(uint256) | uint8 |
| casprFaceOf(uint256) | uint8, (id − 1) mod 9 |
| lockStateOf(uint256) | uint8 |
| locked(uint256) | bool |
| activeWeightWad(uint256) | uint256 |
| atDidOf(uint256) | string |
| tileLabelOf(uint256) | bytes32 |
| stackedAvatarHash(uint256[]) | bytes32 |

Also verified balanceOf(address) → uint256, getApproved(uint256) → address, isApprovedForAll(address,address) → bool, name(), symbol() and tokenURI(uint256) → string, supportsInterface(bytes4) → bool. Lines 433–436 and unit tests at 145–151 accept ERC-165 0x01ffc9a7, ERC-721 0x80ac58cd, metadata 0x5b5e139f, ERC-4906 0x49064906 and ERC-5192 0xb45a3c0e. Both 0xffffffff and 0x00000000 return false.

## Metadata and limits

Lines 416–430 and 498–545 build JSON from constants, decimal IDs, base64, fixed-width hex and validated DIDs. The required did:plc: prefix and 24 lowercase a–z or 2–7 characters exclude quotes, backslashes and controls. Optional attributes include their own leading commas. The SVG receives only the face index.

Scratch setup minted IDs 1–9 in cohort 3 with distinct valid DIDs, all-ones labels and external locks. The test measured each external tokenURI call with gasleft and asserted only the 16,770,000 ceiling. The highest sample was 222,371 gas, face Sigma. This samples populated metadata with single-digit IDs, not an exhaustive gas bound.

Strict base64 decoding and JSON and XML parsing yielded five attributes and one SVG polygon per sample. Compared polygon data-tuples from the packed constants in `src/lib/CasprFaces.sol` (54–100) in order with `test/fixtures/CASPr.shape.json` faces Gamma, Delta, Theta, Lambda, Xi, Pi, Sigma, Phi, Psi. All six tuples per face matched. Independently rounded 500 × (2a+b+(2c+d)√15, −b√3−d√45) for each tuple. All 54 points matched and fell inside their viewBoxes.

Solc 0.8.26 produced 17,468 runtime bytes, leaving 7,108 below 24,576. Confirmed by counting deployedBytecode bytes.

## Check log

| Command or inspection | Passed | Failed |
|---|---:|---:|
| curl -fsS for board and two spec reads | 3 | 0 |
| git rev-parse HEAD, git status --short and local source inspection with ls, grep, head, cat, nl and sed | completed | 0 |
| forge fmt --check (before and after scratch) | 2 | 0 |
| forge build --sizes and forge build --offline -q | 2 | 0 |
| forge test --offline before scratch | 62 | 0 |
| forge fmt test/scratch/WU.t.sol | 1 | 0 |
| forge test --match-contract WU -vv | 1 | 0 |
| forge test --offline including scratch | 63 | 0 |
| python3 ABI inspection, size and URI decoding | 15 required views, 1 size, 9 URIs | 0 |
| python3 integer remainder check over both denominator ranges | 12,000 | 0 |
| command -v forge, slither, aderyn | 1 | 2 unavailable |
| test -s docs/review/weights-uri.md | 1 | 0 |

No tests skipped. Slither and Aderyn were absent from PATH and did not run. Scratch checks are temporary. No deployment or live-chain checks were performed. Results apply to this revision and compiler.
