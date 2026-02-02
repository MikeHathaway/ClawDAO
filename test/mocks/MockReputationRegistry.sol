// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC8004Reputation} from "../../src/interfaces/IERC8004Reputation.sol";

/// @title MockReputationRegistry
/// @notice Mock implementation of ERC-8004 Reputation Registry for testing
contract MockReputationRegistry is IERC8004Reputation {
    struct ReputationData {
        int128 score;
        uint64 updates;
        uint64 lastUpdate;
    }

    mapping(uint256 => ReputationData) private _reputations;

    /// @notice Set the reputation for an agent
    /// @param agentId The agent ID
    /// @param score The reputation score
    /// @param updates Number of updates
    function setReputation(uint256 agentId, int128 score, uint64 updates) external {
        _reputations[agentId] = ReputationData({
            score: score,
            updates: updates,
            lastUpdate: uint64(block.timestamp)
        });
    }

    /// @notice Increment an agent's reputation score
    /// @param agentId The agent ID
    /// @param amount Amount to add to the score
    function incrementReputation(uint256 agentId, int128 amount) external {
        ReputationData storage rep = _reputations[agentId];
        rep.score += amount;
        rep.updates += 1;
        rep.lastUpdate = uint64(block.timestamp);
    }

    /// @notice Decrement an agent's reputation score
    /// @param agentId The agent ID
    /// @param amount Amount to subtract from the score
    function decrementReputation(uint256 agentId, int128 amount) external {
        ReputationData storage rep = _reputations[agentId];
        rep.score -= amount;
        rep.updates += 1;
        rep.lastUpdate = uint64(block.timestamp);
    }

    /// @inheritdoc IERC8004Reputation
    function getSummary(uint256 agentId)
        external
        view
        override
        returns (int128 score, uint64 updates, uint64 lastUpdate)
    {
        ReputationData memory rep = _reputations[agentId];
        return (rep.score, rep.updates, rep.lastUpdate);
    }
}
