// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {GuildCaspr12K} from "../../src/GuildCaspr12K.sol";
import {SepoliaMockScoreboardHook} from "../../src/SepoliaMockScoreboardHook.sol";

/// @notice Fuzzes random-sized sets of locked badges and checks that each weight bucket's locked
///         badges never sum past their basis-point cap, and that floor-rounding never loses more than
///         one wei per locked badge of the bucket.
contract WeightBucketsFuzzTest is Test {
    bytes internal constant ALPHABET = "abcdefghijklmnopqrstuvwxyz234567";

    GuildCaspr12K internal guild;
    SepoliaMockScoreboardHook internal hook;
    address internal authority = makeAddr("authority");

    function setUp() public {
        hook = new SepoliaMockScoreboardHook();
        guild = new GuildCaspr12K(address(hook), authority);
    }

    /// @dev Locks a random number of IMD_EXCLUSIVE badges (cohort 0's own bucket) and checks the sum
    ///      of their {activeWeightWad} against {IMD_BUCKET_BPS}.
    /// forge-config: default.fuzz.runs = 512
    function testFuzz_ImdBucketNeverExceedsCap(uint8 countSeed) public {
        uint256 n = bound(countSeed, 1, 24);
        uint256[] memory ids = new uint256[](n);
        for (uint256 i; i < n; ++i) {
            vm.prank(authority);
            ids[i] = guild.mintImdExclusive(_addr(i));
            vm.prank(_addr(i));
            guild.lockAsBadge(ids[i]);
        }

        uint256 bucketWad = guild.IMD_BUCKET_BPS() * 1e14;
        uint256 sum;
        for (uint256 i; i < n; ++i) {
            sum += guild.activeWeightWad(ids[i]);
        }

        assertEq(guild.cohortLockedCount(GuildCaspr12K.Cohort.IMD_EXCLUSIVE), n);
        assertLe(sum, bucketWad);
        assertLt(bucketWad - sum, n);
    }

    /// @dev Locks random-sized sets of PROOF_HOUSE, GAME_LEADERS and ATPROTO_BRIDGE badges (the shared
    ///      core bucket) and checks the sum of their {activeWeightWad} against {CORE_BUCKET_BPS}.
    /// forge-config: default.fuzz.runs = 512
    function testFuzz_CoreBucketNeverExceedsCap(uint8 proofSeed, uint8 leaderSeed, uint8 bridgeSeed) public {
        uint256 nProof = bound(proofSeed, 0, 16);
        uint256 nLeader = bound(leaderSeed, 0, 16);
        uint256 nBridge = bound(bridgeSeed, 0, 16);
        if (nProof + nLeader + nBridge == 0) nProof = 1;

        uint256[] memory ids = new uint256[](nProof + nLeader + nBridge);
        uint256 k;
        for (uint256 i; i < nProof; ++i) {
            address to = _addr(1000 + i);
            vm.prank(to);
            ids[k] = guild.mintProofHouse();
            vm.prank(to);
            guild.lockAsBadge(ids[k]);
            ++k;
        }
        for (uint256 i; i < nLeader; ++i) {
            address to = _addr(2000 + i);
            vm.startPrank(to);
            hook.postMockScore(1);
            ids[k] = guild.mintGameLeader();
            guild.lockAsBadge(ids[k]);
            vm.stopPrank();
            ++k;
        }
        for (uint256 i; i < nBridge; ++i) {
            address to = _addr(3000 + i);
            vm.startPrank(to);
            ids[k] = guild.mintAtprotoBridge(_did(i));
            guild.lockAsBadge(ids[k]);
            vm.stopPrank();
            ++k;
        }

        uint256 n = ids.length;
        uint256 bucketWad = guild.CORE_BUCKET_BPS() * 1e14;
        uint256 sum;
        for (uint256 i; i < n; ++i) {
            sum += guild.activeWeightWad(ids[i]);
        }

        uint256 lockedCore = guild.cohortLockedCount(GuildCaspr12K.Cohort.PROOF_HOUSE)
            + guild.cohortLockedCount(GuildCaspr12K.Cohort.GAME_LEADERS)
            + guild.cohortLockedCount(GuildCaspr12K.Cohort.ATPROTO_BRIDGE);
        assertEq(lockedCore, n);
        assertLe(sum, bucketWad);
        assertLt(bucketWad - sum, n);
    }

    // Helpers -------------------------------------------------------------------------------------

    function _addr(uint256 i) internal pure returns (address) {
        return address(uint160(uint256(keccak256(abi.encode("weight-bucket-addr", i)))));
    }

    function _did(uint256 i) internal pure returns (string memory) {
        bytes memory suffix = new bytes(24);
        for (uint256 j; j < 23; ++j) {
            suffix[j] = "a";
        }
        suffix[23] = ALPHABET[i % 32];
        return string.concat("did:plc:", string(suffix));
    }
}
