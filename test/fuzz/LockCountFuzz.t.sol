// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {GuildCaspr12K} from "../../src/GuildCaspr12K.sol";
import {SepoliaMockScoreboardHook} from "../../src/SepoliaMockScoreboardHook.sol";

/// @notice Fuzzes random sequences of lock, unlock and transfer calls over a fixed set of badges and
///         checks that `cohortLockedCount` always equals the number of those badges actually locked,
///         whichever calls succeeded or reverted along the way.
contract LockCountFuzzTest is Test {
    uint256 internal constant N = 6;
    uint256 internal constant STEPS = 24;

    GuildCaspr12K internal guild;
    SepoliaMockScoreboardHook internal hook;
    address internal authority = makeAddr("authority");
    address[4] internal wallets;
    uint256[N] internal ids;
    address[N] internal owner;
    bool[N] internal locked;

    function setUp() public {
        hook = new SepoliaMockScoreboardHook();
        guild = new GuildCaspr12K(address(hook), authority);
        wallets = [makeAddr("w0"), makeAddr("w1"), makeAddr("w2"), makeAddr("w3")];
        for (uint256 i; i < N; ++i) {
            address to = wallets[i % 4];
            vm.prank(to);
            ids[i] = guild.mintProofHouse();
            owner[i] = to;
        }
    }

    /// forge-config: default.fuzz.runs = 1000
    function testFuzz_CohortLockedCountMatchesLockedTokens(uint256 seed) public {
        for (uint256 step; step < STEPS; ++step) {
            uint256 idx = bound(uint256(keccak256(abi.encode(seed, step, "idx"))), 0, N - 1);
            uint256 action = bound(uint256(keccak256(abi.encode(seed, step, "action"))), 0, 2);
            uint256 targetIdx = bound(uint256(keccak256(abi.encode(seed, step, "target"))), 0, 3);

            if (action == 0) {
                _tryLock(idx);
            } else if (action == 1) {
                _tryUnlock(idx);
            } else {
                _tryTransfer(idx, wallets[targetIdx]);
            }

            assertEq(guild.cohortLockedCount(GuildCaspr12K.Cohort.PROOF_HOUSE), _countLocked());
            for (uint256 i; i < N; ++i) {
                assertEq(guild.ownerOf(ids[i]), owner[i]);
                assertEq(guild.locked(ids[i]), locked[i]);
            }
        }
    }

    // Helpers -------------------------------------------------------------------------------------

    function _tryLock(uint256 idx) internal {
        if (!locked[idx]) {
            vm.prank(owner[idx]);
            guild.lockAsBadge(ids[idx]);
            locked[idx] = true;
        } else {
            vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.BadgeLocked.selector, ids[idx]));
            vm.prank(owner[idx]);
            guild.lockAsBadge(ids[idx]);
        }
    }

    function _tryUnlock(uint256 idx) internal {
        if (locked[idx]) {
            vm.prank(owner[idx]);
            guild.unlockFromBadge(ids[idx]);
            locked[idx] = false;
        } else {
            vm.expectRevert(
                abi.encodeWithSelector(
                    GuildCaspr12K.WrongLockState.selector, ids[idx], GuildCaspr12K.LockState.UNLOCKED
                )
            );
            vm.prank(owner[idx]);
            guild.unlockFromBadge(ids[idx]);
        }
    }

    function _tryTransfer(uint256 idx, address to) internal {
        if (locked[idx]) {
            vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.BadgeLocked.selector, ids[idx]));
            vm.prank(owner[idx]);
            guild.transferFrom(owner[idx], to, ids[idx]);
        } else {
            vm.prank(owner[idx]);
            guild.transferFrom(owner[idx], to, ids[idx]);
            owner[idx] = to;
        }
    }

    function _countLocked() internal view returns (uint256 count) {
        for (uint256 i; i < N; ++i) {
            if (locked[i]) ++count;
        }
    }
}
