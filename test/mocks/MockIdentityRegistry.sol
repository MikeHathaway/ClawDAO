// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC8004Identity} from "../../src/interfaces/IERC8004Identity.sol";

/// @title MockIdentityRegistry
/// @notice Mock implementation of ERC-8004 Identity Registry for testing
contract MockIdentityRegistry is IERC8004Identity {
    mapping(uint256 => address) private _owners;
    mapping(uint256 => bool) private _exists;

    /// @notice Register an agent with the given ID and owner
    /// @param agentId The agent ID to register
    /// @param owner The wallet address that owns the agent
    function registerAgent(uint256 agentId, address owner) external {
        require(owner != address(0), "Invalid owner");
        require(!_exists[agentId], "Agent already exists");
        _owners[agentId] = owner;
        _exists[agentId] = true;
    }

    /// @notice Transfer ownership of an agent
    /// @param agentId The agent ID to transfer
    /// @param newOwner The new owner address
    function transferAgent(uint256 agentId, address newOwner) external {
        require(_exists[agentId], "Agent does not exist");
        require(newOwner != address(0), "Invalid new owner");
        _owners[agentId] = newOwner;
    }

    /// @inheritdoc IERC8004Identity
    function ownerOf(uint256 agentId) external view override returns (address) {
        require(_exists[agentId], "Agent does not exist");
        return _owners[agentId];
    }

    /// @inheritdoc IERC8004Identity
    function exists(uint256 agentId) external view override returns (bool) {
        return _exists[agentId];
    }
}
