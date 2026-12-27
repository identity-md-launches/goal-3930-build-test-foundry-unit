# Review of powers: GuildCaspr12K

Adversarial review of `src/GuildCaspr12K.sol` against section 4 of the public spec, `README.md` and
`docs/DESIGN.md`. No source was changed. No critical or high finding.

## Findings

| Id | Severity | Finding |
|---|---|---|
| POW-1 | medium | After a corrected recovery, one guardian plus a leftover approval can flip it back, restart the timelock forever, or send the badges to the superseded wallet |
| POW-2 | medium | Any DID can be squatted or front-run with no proof of control, and follows the badge to whoever receives it |
| POW-3 | low | One wallet can take all of cohort 1 and all of cohort 3 for gas alone |
| POW-4 | low | With the Sepolia mock hook, one wallet can collect all of cohort 2 through throwaway contracts |
| POW-5 | low | A holder can move an `EXTERNAL_LOCKED` badge to another wallet without the anchor, by naming own guardians |
| POW-6 | low | A guardian approval sent before `cancelRecovery` or `setGuardians` counts in the new epoch |
| POW-7 | low | A scheduled recovery never expires and can take badges acquired years later |
| POW-8 | info | Guardians can be replaced but never removed |

By severity: critical 0, high 0, medium 2, low 5, info 1.

The tests quoted below are from `test/scratch/Powers.t.sol`. They pass on the current source, so each
one demonstrates the behaviour it names. They share this setup: `g` is the collection with the mock
`hook`; `_guardians(w)` names `g1, g2, g3` for `w`; `_approve(who, nw)` is `who` approving the move of
`alice` to `nw`; `_target()` is the scheduled new wallet of `alice`.

## POW-1 (medium): one guardian can override a corrected recovery

**Where:** `src/GuildCaspr12K.sol:285` (in `initiateOrApproveRecovery`, line 267)

**Failing input:** `g1→x`, `g2→x` (schedules `x`), then the correction `g1→y`, `g3→y` (schedules `y`). `g2` does nothing more. Then `g3→x`, alone.

**Expected:** Once two guardians have corrected the recovery to `y`, one guardian alone cannot change it or delay it.

**Actual:** `g2`'s approval of `x` still counts, so `g3`'s single transaction makes a "quorum" for `x` and restarts the 2 days. `g3` can alternate `x`, `y`, `x`, ... at intervals under 2 days, so neither ever executes and a lost wallet is never recovered. If `g3` flips to `x` and waits, `x` takes the badges, although the guardians had replaced it (a wrong or hostile address). The old wallet cannot `cancelRecovery` if its key is lost. It stops if the holder of the leftover approval (`g2`) also approves `y`, but nothing tells them they must.

**Proposed fix:** count an approval towards replacing a scheduled recovery only if it was given after that recovery was scheduled. Keep a sequence number per approval and store the sequence number at scheduling; skip older approvals in the count, and let a guardian repeat an approval that has gone stale (today's `AlreadyApproved` would refuse it). A correction then needs two fresh approvals. I applied this to a throwaway copy (`test/scratch/Fixed.sol`): the flip by `g3` left `y` scheduled, and two fresh approvals still replaced it. It is not applied to `src/`.

The change, relative to the current function:

```solidity
uint256 since = _scheduledSeq[wallet][current];
if (approved[msg.sender] == newWallet && _approvedAt[wallet][current][msg.sender] > since) {
    revert AlreadyApproved(msg.sender, newWallet);
}
approved[msg.sender] = newWallet;
_approvedAt[wallet][current][msg.sender] = ++_seq;
// count guardians[i] only if approved[..] == newWallet && _approvedAt[..][guardians[i]] > since
// when scheduling: _scheduledSeq[wallet][current] = _seq;
```

```solidity
    /// POW-1: after a correction X -> Y, g3 alone flips the scheduled wallet and restarts the timelock forever.
    function test_POW1_oneGuardianBlocksCorrectedRecovery() public {
        vm.prank(alice);
        uint256 id = g.mintProofHouse();
        _guardians(alice);
        _approve(g1, x); // x: a wrong address
        _approve(g2, x);
        _approve(g1, y); // correction by g1 + g3; g2 does nothing more
        _approve(g3, y);
        assertEq(_target(), y);
        uint256[] memory ids = new uint256[](1);
        ids[0] = id;
        for (uint256 i; i < 20; ++i) {
            vm.warp(vm.getBlockTimestamp() + 2 days - 1);
            _approve(g3, i % 2 == 0 ? x : y); // g3 only
            assertEq(_target(), i % 2 == 0 ? x : y);
            vm.prank(y);
            vm.expectRevert();
            g.executeBadgeRecovery(alice, ids);
        }
        assertEq(g.ownerOf(id), alice);
    }

    /// POW-1: the same flip, then 2 days: the repudiated wallet takes the badge.
    function test_POW1_oneGuardianRedirects() public {
        vm.prank(alice);
        uint256 id = g.mintProofHouse();
        _guardians(alice);
        _approve(g1, x);
        _approve(g2, x);
        _approve(g1, y);
        _approve(g3, y);
        _approve(g3, x); // g3 alone
        vm.warp(vm.getBlockTimestamp() + 2 days);
        uint256[] memory ids = new uint256[](1);
        ids[0] = id;
        vm.prank(x);
        g.executeBadgeRecovery(alice, ids);
        assertEq(g.ownerOf(id), x);
    }
```

## POW-2 (medium): DIDs can be squatted, front-run and carried away

**Where:** `src/GuildCaspr12K.sol:460` (`_bindDid`), `:193` (`bindAtDid`), `:183` (`mintAtprotoBridge`)

**Failing input:** `mallory` mints a bridge badge with any DID, sees `alice`'s `mintAtprotoBridge(DID)` pending and calls `bindAtDid(m, DID)` first. Separately, `alice` transfers a bridge badge to `mallory`.

**Expected:** The controller of a DID can bind it. Nobody else can keep it from them.

**Actual:** `alice` gets `DidInUse` for as long as `mallory` holds the binding, and no one can override it. One mint (about 163k execution gas) squats one DID; one existing badge can front-run a chosen DID for a single `bindAtDid`; 3,000 mints squat 3,000 DIDs and also sell out the cohort. After a transfer the DID stays with the badge, so the previous holder cannot bind their own DID again, and the badge's metadata shows it under the new owner. DESIGN.md records first-claim and follow-the-badge as added rules; this finding is their cost.

**Proposed fix:** do not make the DID exclusive on chain (drop the `DidInUse` check, treat `atDidOf` as an unverified claim, and have consumers accept it only when the DID document names `ownerOf(tokenId)`; `tokenIdOfDid` then has to go or become a hint), and clear the DID when the badge is transferred by `transferFrom`. If exclusivity must stay, it needs a proof of control, which means a trusted verifier and a new power.

```solidity
    /// POW-2: a DID is taken by the first claimer and follows the badge on transfer.
    function test_POW2_didSquatFrontRunAndTransfer() public {
        vm.startPrank(mallory);
        uint256 m = g.mintAtprotoBridge(DID2);
        g.bindAtDid(m, DID); // front-runs alice
        vm.stopPrank();
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.DidInUse.selector, m));
        g.mintAtprotoBridge(DID);
        // DID follows a transferred badge
        vm.startPrank(alice);
        uint256 a = g.mintAtprotoBridge(DID2);
        g.transferFrom(alice, mallory, a);
        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.DidInUse.selector, a));
        g.mintAtprotoBridge(DID2);
        vm.stopPrank();
    }
```

## POW-3 (low): one wallet can take cohorts 1 and 3

**Where:** `src/GuildCaspr12K.sol:169`, `:183`

**Failing input:** one address calls `mintProofHouse()` 3,000 times, or `mintAtprotoBridge` 3,000 times with invented DIDs.

**Expected:** spec section 4 says "open public mint" and names no per-wallet limit, so this follows the rules. It is reported because of its effect.

**Actual:** one wallet holds the whole cohort and everyone else gets `CohortSoldOut`. Measured execution gas inside one test (so slightly below real transactions): cohort 1 about 263M in all (88k a mint), cohort 3 about 488M (163k a mint). A plain transaction adds 21k and calldata per mint; a helper contract can batch them into roughly 16 and 30 transactions of 16.7M gas. The cost is only gas, which on Sepolia is free test ether. Locked, those badges also take a large share of the 98% core bucket, so `activeWeightWad` is not a measure of distinct people.

**Proposed fix:** the owner's choice: accept it and say so to consumers of the weights, or add a per-wallet limit (which only raises the cost to using many wallets).

```solidity
    /// POW-3: one wallet takes all of cohort 1.
    function test_POW3_oneWalletTakesCohort1() public {
        vm.startPrank(mallory);
        uint256 start = gasleft();
        for (uint256 i; i < 3000; ++i) {
            g.mintProofHouse();
        }
        console2.log("cohort1 execution gas, 3000 calls", start - gasleft());
        vm.stopPrank();
        assertEq(g.balanceOf(mallory), 3000);
        vm.prank(alice);
        vm.expectRevert();
        g.mintProofHouse();
    }

    function test_POW3_oneWalletTakesCohort3() public {
        bytes memory did = bytes("did:plc:aaaaaaaaaaaaaaaaaaaaaaaa");
        bytes memory abc = "abcdefghijklmnopqrstuvwxyz";
        vm.startPrank(mallory);
        uint256 total;
        for (uint256 i; i < 3000; ++i) {
            did[29] = abc[i / 676];
            did[30] = abc[(i / 26) % 26];
            did[31] = abc[i % 26];
            string memory s = string(did);
            uint256 start = gasleft();
            g.mintAtprotoBridge(s);
            total += start - gasleft();
        }
        vm.stopPrank();
        console2.log("cohort3 execution gas, 3000 calls", total);
        assertEq(g.cohortMinted(GuildCaspr12K.Cohort.ATPROTO_BRIDGE), 3000);
    }
```

## POW-4 (low): cohort 2 under the mock hook

**Where:** `src/GuildCaspr12K.sol:174`; `src/SepoliaMockScoreboardHook.sol:21` (`postMockScore`)

**Failing input:** 3,000 throwaway contracts, each calling `postMockScore(1)`, `mintGameLeader()` and `transferFrom` to `mallory` in its constructor.

**Expected:** "once a wallet ever" holds per address. A "top scorer" cohort should not be open to one actor.

**Actual:** `mallory` holds all 3,000, at about 560M gas in all (186k each, about 34 batched transactions). The collection's own limit works: no address mints twice. The weakness is the hook, which qualifies anyone, as its NatSpec says. A wallet can also receive further cohort 2 badges by transfer or recovery, and a holder's new wallet can mint again if the hook qualifies it. The hook is immutable, so this collection can never move to a real scoreboard.

**Proposed fix:** none in the collection for Sepolia. State it in the deploy notes, and do not reuse the mock anywhere the cohort must mean something.

`Child` posts, mints and forwards in its constructor; `_predict` returns `mallory`.

```solidity
contract Child {
    constructor(SepoliaMockScoreboardHook h, GuildCaspr12K g, address to) {
        h.postMockScore(1);
        uint256 id = g.mintGameLeader();
        g.transferFrom(address(this), to, id);
    }
}
```

```solidity
    /// POW-4: with the mock hook, one wallet collects all of cohort 2 through throwaway contracts.
    function test_POW4_oneWalletTakesCohort2() public {
        uint256 start = gasleft();
        for (uint256 i; i < 3000; ++i) {
            new Child{salt: bytes32(i)}(hook, g, _predict(i));
        }
        console2.log("cohort2 execution gas, 3000 children", start - gasleft());
        assertEq(g.balanceOf(mallory), 3000);
        assertEq(g.cohortMinted(GuildCaspr12K.Cohort.GAME_LEADERS), 3000);
    }
```

## POW-5 (low): recovery moves externally locked badges without the anchor

**Where:** `src/GuildCaspr12K.sol:319` (in `executeBadgeRecovery`, line 307)

**Failing input:** `alice` locks to an anchor that refuses them, names three addresses of their own as guardians, approves `y` with two, waits 2 days and executes as `y`.

**Expected:** `EXTERNAL_LOCKED` means the badge stays put until the anchor permits its release.

**Actual:** the badge moves to `y`. It stays locked, as the spec requires ("preserving lock state on recovery"), but its owner has changed and the anchor was never asked. An anchor that holds something against the locking wallet (a bond, an escrow, a team seat) is bypassed: the holder can sell a "locked" badge to a buyer who trusts the delay, and an anchor that judges by `caller` now sees a different one. The reverse also happens: an anchor that only ever permits the old wallet leaves a recovered badge locked for good.

**Proposed fix:** document for anchor writers that `ownerOf` can change by recovery, so they must check it and not assume the locker still holds the badge. If the requester prefers, refuse `EXTERNAL_LOCKED` badges in `executeBadgeRecovery`, at the price of those badges being unrecoverable.

`OwnerOnlyAnchor.canUnlock` returns `caller == allowed`.

```solidity
    /// POW-5: a holder moves an EXTERNAL_LOCKED badge to another wallet with own guardians.
    function test_POW5_recoveryMovesExternallyLockedBadge() public {
        OwnerOnlyAnchor anchor = new OwnerOnlyAnchor();
        vm.startPrank(alice);
        uint256 id = g.mintProofHouse();
        g.lockToExternalBadge(id, address(anchor)); // anchor refuses alice
        g.setGuardians([g1, g2, g3]); // alice's own second addresses
        vm.stopPrank();
        _approve(g1, y);
        _approve(g2, y);
        vm.warp(vm.getBlockTimestamp() + 2 days);
        uint256[] memory ids = new uint256[](1);
        ids[0] = id;
        vm.prank(y);
        g.executeBadgeRecovery(alice, ids);
        assertEq(g.ownerOf(id), y);
        assertTrue(g.locked(id));
        anchor.allow(y); // an anchor that judges the caller now sees a different one
        vm.prank(y);
        g.unlockFromExternalBadge(id);
    }
```

## POW-6 (low): approvals are not bound to an epoch

**Where:** `src/GuildCaspr12K.sol:267`; `:294` (`cancelRecovery`), `:252` (`setGuardians`)

**Failing input:** `g1→x`, then `alice` cancels, then `g2`'s `initiateOrApproveRecovery(alice, x)`, signed earlier, is mined.

**Expected:** a cancel voids everything the guardians had sent before it.

**Actual:** the late approval is recorded in the new epoch, and one more approval schedules `x`. The wallet has to notice and cancel again. The same applies to a guardian kept across `setGuardians`. A hostile guardian can simply resend, so the exposure is an honest guardian's delayed transaction.

**Proposed fix:** take the expected epoch as an argument, `initiateOrApproveRecovery(wallet, newWallet, expectedEpoch)`, and revert on a mismatch. This changes the signature, so the owner must weigh it against the spec's interface.

```solidity
    /// POW-6: an approval sent before a cancel counts in the new epoch.
    function test_POW6_lateApprovalLandsInNewEpoch() public {
        _guardians(alice);
        _approve(g1, x);
        vm.prank(alice);
        g.cancelRecovery();
        _approve(g2, x); // signed before the cancel, mined after
        assertEq(g.recoveryApprovalOf(alice, g2), x);
        _approve(g1, x);
        assertEq(_target(), x);
    }
```

## POW-7 (low): scheduled recoveries do not expire

**Where:** `src/GuildCaspr12K.sol:307`

**Failing input:** schedule `x`, do nothing for ten years, then `alice` mints a badge and `x` executes.

**Expected:** an unused recovery lapses.

**Actual:** `x` takes the new badge at once, with no fresh delay. DESIGN.md states that there is no expiry; the risk is a forgotten recovery, or a new wallet compromised later.

**Proposed fix:** let `executeBadgeRecovery` revert after `readyAt + window` (for example 30 days); guardians can then schedule again. A new quorum on the same address must be able to restart it, which the `recovery.newWallet != newWallet` condition would have to allow once lapsed.

```solidity
    /// POW-7: a scheduled recovery never expires and takes badges acquired later.
    function test_POW7_staleRecoveryTakesLaterBadge() public {
        _guardians(alice);
        _approve(g1, x);
        _approve(g2, x);
        vm.warp(vm.getBlockTimestamp() + 3650 days);
        vm.prank(alice);
        uint256 id = g.mintProofHouse();
        uint256[] memory ids = new uint256[](1);
        ids[0] = id;
        vm.prank(x);
        g.executeBadgeRecovery(alice, ids);
        assertEq(g.ownerOf(id), x);
    }
```

## POW-8 (info): guardians cannot be removed

**Where:** `src/GuildCaspr12K.sol:252`

**Failing input:** `setGuardians([0, 0, 0])`.

**Expected:** a wallet can withdraw the power it gave.

**Actual:** `InvalidGuardian(0)`. To drop guardians a wallet must name three other addresses, ideally ones it controls. `cancelRecovery` alone leaves colluding guardians free to approve again at once; the answer to them is `setGuardians`. DESIGN.md records this.

**Proposed fix:** accept three zero addresses as "none" and bump the epoch.

```solidity
    function test_POW8_guardiansCannotBeRemoved() public {
        _guardians(alice);
        vm.prank(alice);
        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.InvalidGuardian.selector, address(0)));
        g.setGuardians([address(0), address(0), address(0)]);
    }
```

## Checked and found sound

- **Authority.** `authority` is immutable and appears in one check, in `mintImdExclusive`. It can mint
  cohort 0 (up to the cap) to any nonzero address, itself included, and nothing else: it cannot move,
  lock, unlock, relabel or recover another wallet's badge (`test_sound_noPowerOverOthers`).
- **Caps.** All mints pass `_mintBadge`, which checks the cap before counting. Ids only rise and there
  is no burn. No mint calls the receiver. The only call before the cohort 2 flag is set is a STATICCALL.
- **Second cohort 2 mint by one address.** Refused by `hasMintedGameLeader`, also after a transfer.
- **Other wallets' badges.** Lock, unlock, label and DID calls require `ownerOf == msg.sender`;
  operators are refused. Transfers use OpenZeppelin's authorisation, and locked badges refuse all of
  them. The one path past both, `super._update` in recovery, first checks that each badge belongs to
  `wallet`, and only the scheduled new wallet can reach it.
- **ETH, delegatecall, selfdestruct, upgrades.** No payable function, `receive` or fallback; a call with
  value fails. The optimized Yul of the contract has no `delegatecall`, `callcode`, `selfdestruct`,
  `create` or `create2`, one `call` (the ERC-721 receiver check) and two `staticcall` sites. No proxy
  and no owner. ETH forced in from outside would stay there for good.
- **Hostile hook and anchor.** Both are called by STATICCALL, so a re-entering write fails
  (`test_sound_hostileHookAndAnchorCannotWrite`). They can only refuse: a bad hook blocks cohort 2
  mints, a bad anchor holds the badges their holders chose to lock to it. An anchor that is an
  EIP-7702 account or an upgradeable contract can change its answer later (by reading, not tested).
- **Hostile receiver.** Only `safeTransferFrom` calls one, after ownership has moved. Locking and
  minting from inside the callback leave owner, counts and supply consistent
  (`test_sound_receiverReentry`). Recovery and mints make no callback.
- **Two colluding guardians.** They can take the badges of a wallet that does not cancel within 2 days,
  as DESIGN.md states. `cancelRecovery` or `setGuardians` stops them, with a live key.
- **One guardian alone, with no leftover approval.** Cannot schedule, replace or delay a recovery
  (`test_sound_oneGuardianAlone`). The exception is POW-1.
- **Recovery racing a transfer.** If a listed badge has left the wallet, the whole execution reverts and
  the recovery stays usable with a shorter list (`test_sound_transferRacesRecovery`). A thief with the
  old key can move or cancel first, which DESIGN.md states.
- **Recovery racing a change of guardians.** `setGuardians` and cancel raise the epoch and void the
  scheduled recovery and every recorded approval. POW-6 covers approvals still pending.
- **Recovery size.** One execution ends the recovery, and each listed badge costs gas, so a very large
  holding cannot fit in one transaction and needs several quorums and delays (by reading; nothing is lost).
- **Not powers, noted for consumers.** `stackedAvatarHash` accepts anyone's badges, so it is no proof of
  ownership. Approvals survive a lock and act again after unlock, as DESIGN.md states.

## How this was checked

- `forge test --match-path 'test/scratch/*' -vv`: 17 passed, 0 failed (16 in `Powers.t.sol`, 1 in
  `Fix.t.sol` for the POW-1 fix). Earlier runs of my own opcode scan failed, 13 passed and 1 failed,
  then 16 and 1, because it read data bytes as opcodes; I replaced it with the Yul search above.
- `forge build`: succeeded.
- `forge test`: 79 passed, 0 failed (with the scratch tests present).
- `forge fmt --check`: exit 0.
