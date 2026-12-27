// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title IScoreboardHook
/// @notice Read side of a scoreboard that gates the GAME_LEADERS cohort.
interface IScoreboardHook {
    /// @notice Whether `account` currently qualifies as a top scorer.
    function isQualifiedTopScorer(address account) external view returns (bool);
}
