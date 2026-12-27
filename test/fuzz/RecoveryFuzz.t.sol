// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {GuildCaspr12K} from "../../src/GuildCaspr12K.sol";
import {SepoliaMockScoreboardHook} from "../../src/SepoliaMockScoreboardHook.sol";

/// @notice Fuzzes the execution moment of a scheduled recovery around its 2-day timelock, and checks
///         that execution reverts `RecoveryNotReady` strictly before `readyAt` and succeeds from
///         exactly `readyAt` onward, carrying the badge's lock state across untouched.
contract RecoveryFuzzTest is Test {
    GuildCaspr12K internal guild;
    SepoliaMockScoreboardHook internal hook;
    address internal authority = makeAddr("authority");
    address internal alice = makeAddr("alice");
    address internal newWallet = makeAddr("newWallet");
    address internal g1 = makeAddr("g1");
    address internal g2 = makeAddr("g2");
    address internal g3 = makeAddr("g3");

    function setUp() public {
        hook = new SepoliaMockScoreboardHook();
        guild = new GuildCaspr12K(address(hook), authority);
    }

    /// forge-config: default.fuzz.runs = 1000
    function testFuzz_RecoveryReadyBoundary(uint256 offsetSeed, bool lockBadge) public {
        vm.prank(alice);
        uint256 tokenId = guild.mintProofHouse();
        if (lockBadge) {
            vm.prank(alice);
            guild.lockAsBadge(tokenId);
        }

        vm.prank(alice);
        guild.setGuardians([g1, g2, g3]);
        vm.prank(g1);
        guild.initiateOrApproveRecovery(alice, newWallet);
        vm.prank(g2);
        guild.initiateOrApproveRecovery(alice, newWallet);

        (address scheduledNewWallet, uint256 readyAt) = guild.recoveryOf(alice);
        assertEq(scheduledNewWallet, newWallet);
        assertEq(readyAt, vm.getBlockTimestamp() + guild.RECOVERY_DELAY());

        // Land within one day either side of readyAt, never before genesis.
        int256 offset = int256(bound(offsetSeed, 0, 2 days)) - int256(1 days);
        uint256 target = offset >= 0 ? readyAt + uint256(offset) : readyAt - uint256(-offset);
        vm.warp(target);

        uint256[] memory ids = new uint256[](1);
        ids[0] = tokenId;

        if (vm.getBlockTimestamp() < readyAt) {
            vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.RecoveryNotReady.selector, readyAt));
            vm.prank(newWallet);
            guild.executeBadgeRecovery(alice, ids);
            assertEq(guild.ownerOf(tokenId), alice);
        } else {
            vm.prank(newWallet);
            guild.executeBadgeRecovery(alice, ids);
            assertEq(guild.ownerOf(tokenId), newWallet);
            assertEq(guild.locked(tokenId), lockBadge);
        }
    }

    /// @dev A third approval on an already-scheduled new wallet must not push `readyAt` out, whatever
    ///      moment it lands at relative to the original schedule.
    /// forge-config: default.fuzz.runs = 1000
    function testFuzz_ThirdApprovalNeverExtendsTimelock(uint256 delaySeed) public {
        vm.prank(alice);
        guild.setGuardians([g1, g2, g3]);
        vm.prank(g1);
        guild.initiateOrApproveRecovery(alice, newWallet);
        vm.prank(g2);
        guild.initiateOrApproveRecovery(alice, newWallet);
        (, uint256 readyAt) = guild.recoveryOf(alice);

        uint256 delay = bound(delaySeed, 0, 3 days);
        vm.warp(vm.getBlockTimestamp() + delay);

        vm.prank(g3);
        guild.initiateOrApproveRecovery(alice, newWallet);
        (address scheduledNewWallet, uint256 readyAtAfter) = guild.recoveryOf(alice);
        assertEq(scheduledNewWallet, newWallet);
        assertEq(readyAtAfter, readyAt);
    }
}
