// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title IERC8004Reputation
/// @notice Interface for ERC-8004 Reputation Registry
/// @dev Defines the minimal interface for querying agent reputation scores
interface IERC8004Reputation {
    /// @notice Get the reputation summary for an agent
    /// @param agentId The unique identifier of the agent
    /// @return score The agent's reputation score (can be negative)
    /// @return updates The number of reputation updates the agent has received
    /// @return lastUpdate Timestamp of the last reputation update
    function getSummary(uint256 agentId)
        external
        view
        returns (int128 score, uint64 updates, uint64 lastUpdate);
}
