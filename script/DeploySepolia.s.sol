// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {GuildCaspr12K} from "../src/GuildCaspr12K.sol";
import {SepoliaMockScoreboardHook} from "../src/SepoliaMockScoreboardHook.sol";

/// @notice Deploys the testnet scoreboard mock and its CASPr collection on Sepolia.
contract DeploySepolia is Script {
    error WrongChainId(uint256 actual);

    uint256 public constant SEPOLIA_CHAIN_ID = 11_155_111;
    address public constant AUTHORITY = 0x293a101C65A367263141E0F354f1c6fCD190CEf3;

    function run() public returns (SepoliaMockScoreboardHook hook, GuildCaspr12K guild) {
        if (block.chainid != SEPOLIA_CHAIN_ID) revert WrongChainId(block.chainid);

        vm.startBroadcast();
        (hook, guild) = deploy();
        vm.stopBroadcast();
    }

    function deploy() public returns (SepoliaMockScoreboardHook hook, GuildCaspr12K guild) {
        hook = new SepoliaMockScoreboardHook();
        guild = new GuildCaspr12K(address(hook), AUTHORITY);
    }
}
