// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title IERC8004Identity
/// @notice Interface for ERC-8004 Identity Registry
/// @dev Defines the minimal interface for agent identity verification
interface IERC8004Identity {
    /// @notice Get the wallet address that owns a given agent ID
    /// @param agentId The unique identifier of the agent
    /// @return The wallet address that owns the agent
    function ownerOf(uint256 agentId) external view returns (address);

    /// @notice Check if an agent ID exists in the registry
    /// @param agentId The unique identifier of the agent
    /// @return True if the agent exists, false otherwise
    function exists(uint256 agentId) external view returns (bool);
}
