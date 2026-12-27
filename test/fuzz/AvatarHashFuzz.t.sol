// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {GuildCaspr12K} from "../../src/GuildCaspr12K.sol";
import {SepoliaMockScoreboardHook} from "../../src/SepoliaMockScoreboardHook.sol";

/// @notice Fuzzes random-length, random-order (with repeats) lists of minted badges, some labelled,
///         into `stackedAvatarHash`, and checks the result against an independently computed hash,
///         and that reordering or an empty or unminted-id list behave as specified.
contract AvatarHashFuzzTest is Test {
    uint256 internal constant M = 10;

    GuildCaspr12K internal guild;
    SepoliaMockScoreboardHook internal hook;
    address internal authority = makeAddr("authority");
    address internal alice = makeAddr("alice");

    uint256[M] internal mintedIds;

    function setUp() public {
        hook = new SepoliaMockScoreboardHook();
        guild = new GuildCaspr12K(address(hook), authority);
        for (uint256 i; i < M; ++i) {
            vm.prank(alice);
            mintedIds[i] = guild.mintProofHouse();
        }
    }

    /// forge-config: default.fuzz.runs = 1000
    function testFuzz_StackedAvatarHashMatchesModel(uint256 seed, uint8 listLenSeed, uint256 labelMaskSeed) public {
        for (uint256 i; i < M; ++i) {
            if ((bound(labelMaskSeed, 0, (1 << M) - 1) >> i) & 1 == 1) {
                bytes32 label = keccak256(abi.encode(seed, "label", i));
                vm.prank(alice);
                guild.setSwornTileLabel(mintedIds[i], label);
            }
        }

        uint256 listLen = bound(listLenSeed, 1, 20);
        uint256[] memory list = new uint256[](listLen);
        uint8[] memory expFaces = new uint8[](listLen);
        bytes32[] memory expLabels = new bytes32[](listLen);
        for (uint256 j; j < listLen; ++j) {
            uint256 idx = bound(uint256(keccak256(abi.encode(seed, "idx", j))), 0, M - 1);
            list[j] = mintedIds[idx];
            expFaces[j] = guild.casprFaceOf(mintedIds[idx]);
            expLabels[j] = guild.tileLabelOf(mintedIds[idx]);
        }

        bytes32 expected = keccak256(abi.encode(list, expFaces, expLabels));
        assertEq(guild.stackedAvatarHash(list), expected);
    }

    /// @dev Reversing a list of at least two distinct tokens must change the hash whenever the tokens
    ///      differ in face or label, since the hash is taken over the list in order.
    /// forge-config: default.fuzz.runs = 1000
    function testFuzz_StackedAvatarHashOrderMatters(uint256 seed) public view {
        uint256 idxA = bound(uint256(keccak256(abi.encode(seed, "a"))), 0, M - 1);
        uint256 idxB = (idxA + 1 + bound(uint256(keccak256(abi.encode(seed, "b"))), 0, M - 2)) % M;
        uint256 idA = mintedIds[idxA];
        uint256 idB = mintedIds[idxB];

        uint256[] memory forward = new uint256[](2);
        forward[0] = idA;
        forward[1] = idB;
        uint256[] memory backward = new uint256[](2);
        backward[0] = idB;
        backward[1] = idA;

        assertNotEq(guild.stackedAvatarHash(forward), guild.stackedAvatarHash(backward));
    }

    /// forge-config: default.fuzz.runs = 256
    function testFuzz_StackedAvatarHashRevertsOnUnmintedId(uint256 unmintedOffset) public {
        uint256 tokenId = guild.totalSupply() + 1 + bound(unmintedOffset, 0, 1_000_000);
        uint256[] memory list = new uint256[](1);
        list[0] = tokenId;
        vm.expectRevert();
        guild.stackedAvatarHash(list);
    }

    function test_StackedAvatarHashRevertsOnEmptyList() public {
        uint256[] memory list = new uint256[](0);
        vm.expectRevert(GuildCaspr12K.EmptyTokenList.selector);
        guild.stackedAvatarHash(list);
    }
}
