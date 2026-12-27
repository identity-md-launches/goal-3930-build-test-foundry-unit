// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {SepoliaMockScoreboardHook} from "../../src/SepoliaMockScoreboardHook.sol";
import {IScoreboardHook} from "../../src/interfaces/IScoreboardHook.sol";

contract SepoliaMockScoreboardHookTest is Test {
    SepoliaMockScoreboardHook internal hook;

    function setUp() public {
        hook = new SepoliaMockScoreboardHook();
    }

    function testFuzz_NobodyIsQualifiedBeforePosting(address account) public view {
        assertFalse(IScoreboardHook(address(hook)).isQualifiedTopScorer(account));
        assertEq(hook.mockScoreOf(account), 0);
    }

    function testFuzz_PostingQualifiesOnlyTheCaller(address account, address other, uint256 score) public {
        vm.assume(account != other);

        vm.expectEmit(address(hook));
        emit SepoliaMockScoreboardHook.MockScorePosted(account, score);
        vm.prank(account);
        hook.postMockScore(score);

        assertTrue(IScoreboardHook(address(hook)).isQualifiedTopScorer(account));
        assertEq(hook.mockScoreOf(account), score);
        assertFalse(hook.isQualifiedTopScorer(other));
        assertEq(hook.mockScoreOf(other), 0);
    }

    function test_ZeroScoreQualifies() public {
        hook.postMockScore(0);
        assertTrue(hook.isQualifiedTopScorer(address(this)));
    }

    function testFuzz_QualificationSurvivesLowerScoreAndTime(uint256 first, uint256 second, uint32 elapsed) public {
        hook.postMockScore(first);
        vm.warp(vm.getBlockTimestamp() + elapsed);
        assertTrue(hook.isQualifiedTopScorer(address(this)));

        hook.postMockScore(second);
        assertTrue(hook.isQualifiedTopScorer(address(this)));
        assertEq(hook.mockScoreOf(address(this)), second);
    }
}
