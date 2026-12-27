// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {DeploySepolia} from "../../script/DeploySepolia.s.sol";
import {GuildCaspr12K} from "../../src/GuildCaspr12K.sol";
import {SepoliaMockScoreboardHook} from "../../src/SepoliaMockScoreboardHook.sol";

contract DeploySepoliaTest is Test {
    DeploySepolia internal deployer;

    function setUp() public {
        deployer = new DeploySepolia();
    }

    function test_RunRevertsOnAnotherChain() public {
        vm.chainId(1);
        vm.expectRevert(abi.encodeWithSelector(DeploySepolia.WrongChainId.selector, uint256(1)));
        deployer.run();
    }

    function test_DeployWiresHookAuthorityAndCollection() public {
        (SepoliaMockScoreboardHook hook, GuildCaspr12K guild) = deployer.deploy();

        assertTrue(address(hook) != address(0));
        assertEq(address(guild.scoreboardHook()), address(hook));
        assertEq(guild.authority(), 0x293a101C65A367263141E0F354f1c6fCD190CEf3);
        assertEq(guild.name(), "CASPr Guild Badges");
        assertEq(guild.symbol(), "CASPR");
        assertEq(guild.totalSupply(), 0);
    }

    function test_DeployedMockQualifiesCohortTwoMint() public {
        (SepoliaMockScoreboardHook hook, GuildCaspr12K guild) = deployer.deploy();
        address player = makeAddr("player");

        vm.startPrank(player);
        hook.postMockScore(42);
        uint256 tokenId = guild.mintGameLeader();
        vm.stopPrank();

        assertEq(tokenId, 1);
        assertEq(guild.ownerOf(tokenId), player);
        assertEq(uint8(guild.cohortOf(tokenId)), 2);
        assertEq(guild.cohortMinted(GuildCaspr12K.Cohort.GAME_LEADERS), 1);
    }

    function test_OnlyAuthorityMintsCohortZero() public {
        (, GuildCaspr12K guild) = deployer.deploy();
        address recipient = makeAddr("recipient");
        address other = makeAddr("other");

        vm.expectRevert(abi.encodeWithSelector(GuildCaspr12K.NotAuthority.selector, other));
        vm.prank(other);
        guild.mintImdExclusive(recipient);

        vm.prank(deployer.AUTHORITY());
        uint256 tokenId = guild.mintImdExclusive(recipient);

        assertEq(tokenId, 1);
        assertEq(guild.ownerOf(tokenId), recipient);
        assertEq(uint8(guild.cohortOf(tokenId)), 0);
        assertEq(guild.cohortMinted(GuildCaspr12K.Cohort.IMD_EXCLUSIVE), 1);
    }
}
