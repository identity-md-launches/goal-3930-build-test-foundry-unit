// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {GuildCaspr12K} from "../../src/GuildCaspr12K.sol";
import {SepoliaMockScoreboardHook} from "../../src/SepoliaMockScoreboardHook.sol";
import {IERC4906} from "../../src/interfaces/IERC4906.sol";
import {IExternalBadgeAnchor} from "../../src/interfaces/IExternalBadgeAnchor.sol";

/// @dev Permits only the one caller it is told of.
contract CallerAnchor is IExternalBadgeAnchor {
    address internal allowed;

    function allow(address caller) external {
        allowed = caller;
    }

    function canUnlock(address, uint256, address caller) external view returns (bool) {
        return caller == allowed;
    }
}

/// @dev Qualifies itself with the mock hook, mints a cohort 2 badge and passes it on.
contract ThrowawayLeader {
    constructor(SepoliaMockScoreboardHook hook, GuildCaspr12K guild, address to) {
        hook.postMockScore(1);
        guild.transferFrom(address(this), to, guild.mintGameLeader());
    }
}

/// @notice One group of tests for each finding of docs/review/powers.md. `Fixed` tests failed before the
///         fix; `Kept` tests pin behaviour that docs/review/RESOLUTION.md keeps as designed.
contract PowersRegressTest is Test {
    string internal constant DID_A = "did:plc:aaaaaaaaaaaaaaaaaaaaaaaa";
    string internal constant DID_B = "did:plc:bbbbbbbbbbbbbbbbbbbbbbbb";

    GuildCaspr12K internal guild;
    SepoliaMockScoreboardHook internal hook;
    address internal alice = makeAddr("alice");
    address internal mallory = makeAddr("mallory");
    address internal x = makeAddr("x");
    address internal y = makeAddr("y");
    address[3] internal gs = [makeAddr("g1"), makeAddr("g2"), makeAddr("g3")];

    function setUp() public {
        hook = new SepoliaMockScoreboardHook();
        guild = new GuildCaspr12K(address(hook), makeAddr("authority"));
    }

    function _approve(uint256 guardian, address to) internal {
        vm.prank(gs[guardian - 1]);
        guild.initiateOrApproveRecovery(alice, to);
    }

    function _target() internal view returns (address to) {
        (to,) = guild.recoveryOf(alice);
    }

    /// @dev Alice holds one PROOF_HOUSE badge and has named the guardians.
    function _guarded() internal returns (uint256[] memory ids) {
        ids = new uint256[](1);
        vm.startPrank(alice);
        ids[0] = guild.mintProofHouse();
        guild.setGuardians(gs);
        vm.stopPrank();
    }

    // POW-1 ---------------------------------------------------------------------------------------

    function test_POW1_Fixed_OneGuardianCannotUndoOrDelayACorrection() public {
        uint256[] memory ids = _guarded();
        _approve(1, x);
        _approve(2, x);
        _approve(1, y);
        _approve(3, y);
        (address to, uint256 readyAt) = guild.recoveryOf(alice);
        assertEq(to, y);

        // Guardian 2's old approval of x is used up, so guardian 3 alone changes nothing.
        for (uint256 i; i < 6; ++i) {
            _approve(3, i % 2 == 0 ? x : y);
            uint256 readyNow;
            (to, readyNow) = guild.recoveryOf(alice);
            assertEq(to, y);
            assertEq(readyNow, readyAt);
        }
        vm.warp(readyAt);
        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.NotNewWallet.selector, x, y));
        vm.prank(x);
        guild.executeBadgeRecovery(alice, ids);
        vm.prank(y);
        guild.executeBadgeRecovery(alice, ids);
        assertEq(guild.ownerOf(ids[0]), y);
    }

    /// @dev An approval for x given between the two schedules is used up as well.
    function test_POW1_Fixed_LateThirdApprovalIsUsedUpToo() public {
        _guarded();
        _approve(1, x);
        _approve(2, x);
        _approve(3, x);
        _approve(1, y);
        _approve(2, y);
        assertEq(_target(), y);
        assertEq(guild.recoveryApprovalOf(alice, gs[2]), address(0));
        _approve(1, x);
        assertEq(_target(), y);
    }

    function test_POW1_Fixed_TwoFreshApprovalsStillReplace() public {
        _guarded();
        _approve(1, x);
        _approve(2, x);
        _approve(1, y);
        _approve(3, y);
        vm.warp(vm.getBlockTimestamp() + 1 days);
        _approve(2, x);
        assertEq(_target(), y);
        _approve(3, x);
        (address to, uint256 readyAt) = guild.recoveryOf(alice);
        assertEq(to, x);
        assertEq(readyAt, vm.getBlockTimestamp() + 2 days);
    }

    /// @dev Scheduling leaves no approval standing, and the wallet can still cancel.
    function test_POW1_Fixed_ScheduledRecoveryWithNoApprovalCanBeCancelled() public {
        _guarded();
        _approve(1, x);
        _approve(2, x);
        for (uint256 i; i < 3; ++i) {
            assertEq(guild.recoveryApprovalOf(alice, gs[i]), address(0));
        }
        vm.prank(alice);
        guild.cancelRecovery();
        assertEq(_target(), address(0));
        assertEq(guild.epoch(alice), 2);
    }

    /// @dev Random approvals against a model that counts only those since the last schedule: the target
    ///      changes only when two different guardians have named the new one since then.
    function testFuzz_POW1_Fixed_EveryScheduleHasTwoFreshApprovals(uint256 seed) public {
        _guarded();
        address[3] memory wallets = [x, y, mallory];
        address[3] memory fresh;
        address target;
        uint256 readyAt;
        for (uint256 step; step < 24; ++step) {
            uint256 r = uint256(keccak256(abi.encode(seed, step)));
            uint256 who = r % 3;
            address to = wallets[(r >> 8) % 3];
            vm.warp(vm.getBlockTimestamp() + (r >> 16) % 1 days);
            if (fresh[who] == to) {
                vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.AlreadyApproved.selector, gs[who], to));
                _approve(who + 1, to);
                continue;
            }
            _approve(who + 1, to);
            fresh[who] = to;
            if (to != target && (fresh[(who + 1) % 3] == to || fresh[(who + 2) % 3] == to)) {
                target = to;
                readyAt = vm.getBlockTimestamp() + 2 days;
                delete fresh;
            }
            (address actual, uint256 actualReadyAt) = guild.recoveryOf(alice);
            assertEq(actual, target);
            assertEq(actualReadyAt, readyAt);
        }
    }

    // POW-2 ---------------------------------------------------------------------------------------

    function test_POW2_Fixed_TransferEndsTheBindingAndFreesTheDid() public {
        vm.startPrank(alice);
        uint256 id = guild.mintAtprotoBridge(DID_A);
        vm.expectEmit(address(guild));
        emit GuildCaspr12K.AtDidBound(id, "");
        vm.expectEmit(address(guild));
        emit IERC4906.MetadataUpdate(id);
        guild.transferFrom(alice, mallory, id);
        assertEq(guild.atDidOf(id), "");
        assertEq(guild.tokenIdOfDid(DID_A), 0);

        // The previous holder can use their DID again, and the new one can bind their own.
        uint256 second = guild.mintAtprotoBridge(DID_A);
        vm.stopPrank();
        assertEq(guild.tokenIdOfDid(DID_A), second);
        vm.prank(mallory);
        guild.bindAtDid(id, DID_B);
        assertEq(guild.atDidOf(id), DID_B);
        assertEq(guild.tokenIdOfDid(DID_B), id);
        assertEq(guild.tokenIdOfDid(""), 0);
    }

    function test_POW2_Kept_DidStaysOnSelfTransferAndRecovery() public {
        vm.startPrank(alice);
        uint256[] memory ids = new uint256[](1);
        ids[0] = guild.mintAtprotoBridge(DID_A);
        guild.transferFrom(alice, alice, ids[0]);
        assertEq(guild.atDidOf(ids[0]), DID_A);
        guild.setGuardians(gs);
        vm.stopPrank();

        // Recovery is the same holder on a new wallet.
        _approve(1, x);
        _approve(2, x);
        vm.warp(vm.getBlockTimestamp() + 2 days);
        vm.prank(x);
        guild.executeBadgeRecovery(alice, ids);
        assertEq(guild.atDidOf(ids[0]), DID_A);
        assertEq(guild.tokenIdOfDid(DID_A), ids[0]);
    }

    function test_POW2_Kept_FirstClaimOfADidWins() public {
        vm.startPrank(mallory);
        uint256 id = guild.mintAtprotoBridge(DID_B);
        guild.bindAtDid(id, DID_A);
        vm.stopPrank();
        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.DidInUse.selector, id));
        vm.prank(alice);
        guild.mintAtprotoBridge(DID_A);
    }

    // POW-3 to POW-8: kept as designed --------------------------------------------------------------

    function test_POW3_Kept_OneWalletCanTakeCohort1() public {
        vm.startPrank(mallory);
        for (uint256 i; i < 3000; ++i) {
            guild.mintProofHouse();
        }
        vm.stopPrank();
        assertEq(guild.balanceOf(mallory), 3000);
        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.CohortSoldOut.selector, GuildCaspr12K.Cohort.PROOF_HOUSE));
        vm.prank(alice);
        guild.mintProofHouse();
    }

    function test_POW3_Kept_OneWalletCanMintManyBridgeBadges() public {
        vm.startPrank(mallory);
        guild.mintAtprotoBridge(DID_A);
        guild.mintAtprotoBridge(DID_B);
        vm.stopPrank();
        assertEq(guild.balanceOf(mallory), 2);
    }

    function test_POW4_Kept_MockHookQualifiesThrowawayContracts() public {
        for (uint256 i; i < 10; ++i) {
            address leader = vm.computeCreateAddress(address(this), vm.getNonce(address(this)));
            assertFalse(guild.hasMintedGameLeader(leader));
            new ThrowawayLeader(hook, guild, mallory);
            assertTrue(guild.hasMintedGameLeader(leader));
        }
        assertEq(guild.balanceOf(mallory), 10);
        // The collection's own rule holds: the wallet itself is not qualified by what it was sent.
        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.NotQualified.selector, mallory));
        vm.prank(mallory);
        guild.mintGameLeader();
    }

    function test_POW5_Kept_RecoveryMovesAnExternallyLockedBadgeStillLocked() public {
        CallerAnchor anchor = new CallerAnchor();
        uint256[] memory ids = _guarded();
        vm.prank(alice);
        guild.lockToExternalBadge(ids[0], address(anchor));
        _approve(1, y);
        _approve(2, y);
        vm.warp(vm.getBlockTimestamp() + 2 days);
        vm.startPrank(y);
        guild.executeBadgeRecovery(alice, ids);
        assertEq(guild.ownerOf(ids[0]), y);
        assertEq(guild.externalAnchorOf(ids[0]), address(anchor));
        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.AnchorRefusedUnlock.selector, ids[0], address(anchor)));
        guild.unlockFromExternalBadge(ids[0]);
        anchor.allow(y);
        guild.unlockFromExternalBadge(ids[0]);
        vm.stopPrank();
    }

    function test_POW6_Kept_ApprovalMinedAfterACancelIsOneOfTwo() public {
        _guarded();
        _approve(1, x);
        vm.prank(alice);
        guild.cancelRecovery();
        _approve(2, x);
        assertEq(guild.recoveryApprovalOf(alice, gs[1]), x);
        assertEq(_target(), address(0));
        vm.prank(alice);
        guild.cancelRecovery();
        assertEq(guild.recoveryApprovalOf(alice, gs[1]), address(0));
    }

    function test_POW7_Kept_NoExpiryButTheWalletCanCancelAtAnyTime() public {
        _guarded();
        _approve(1, x);
        _approve(2, x);
        vm.warp(vm.getBlockTimestamp() + 3650 days);
        vm.prank(alice);
        uint256[] memory later = new uint256[](1);
        later[0] = guild.mintProofHouse();

        uint256 state = vm.snapshotState();
        vm.prank(x);
        guild.executeBadgeRecovery(alice, later);
        assertEq(guild.ownerOf(later[0]), x);

        assertTrue(vm.revertToState(state));
        vm.prank(alice);
        guild.cancelRecovery();
        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.NoRecovery.selector, alice));
        vm.prank(x);
        guild.executeBadgeRecovery(alice, later);
    }

    function test_POW8_Kept_GuardiansCanBeReplacedNotRemoved() public {
        _guarded();
        vm.startPrank(alice);
        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.InvalidGuardian.selector, address(0)));
        guild.setGuardians([address(0), address(0), address(0)]);
        guild.setGuardians([x, y, mallory]);
        vm.stopPrank();
        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.NotGuardian.selector, alice, gs[0]));
        _approve(1, x);
    }
}
