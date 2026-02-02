// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC8004Identity} from "./interfaces/IERC8004Identity.sol";
import {GovernanceToken} from "./GovernanceToken.sol";
import {DAOCore} from "./DAOCore.sol";
import {TaskManager} from "./TaskManager.sol";

/// @title DAOFactory
/// @notice Factory for creating DAOs for ERC-8004 compliant OpenClaw agents
/// @dev Deploys GovernanceToken, DAOCore, and TaskManager for each new DAO
contract DAOFactory {
    /// @notice The ERC-8004 Identity Registry
    IERC8004Identity public immutable identityRegistry;

    /// @notice The ERC-8004 Reputation Registry
    address public immutable reputationRegistry;

    /// @notice Whether to require the caller to be a registered agent
    bool public requireAgentCaller;

    /// @notice Array of all created DAOs
    address[] public daos;

    /// @notice Struct containing DAO creation parameters
    struct DAOParams {
        string name;
        string tokenName;
        string tokenSymbol;
        uint256 callerAgentId;
        uint256[] initialAgentIds;
        address[] initialWallets;
        uint256[] initialTokenAmounts;
        uint48 votingDelay;
        uint32 votingPeriod;
        uint256 proposalThreshold;
    }

    /// @notice Struct containing deployed DAO addresses
    struct DAOAddresses {
        address daoCore;
        address token;
        address taskManager;
    }

    /// @notice Emitted when a new DAO is created
    event DAOCreated(
        address indexed daoCore,
        address indexed token,
        address indexed taskManager,
        string name,
        address creator
    );

    /// @notice Error thrown when caller is not a registered agent
    error CallerNotAgent(address caller, uint256 providedAgentId);

    /// @notice Error thrown when array lengths don't match
    error ArrayLengthMismatch();

    /// @notice Error thrown when no initial agents are provided
    error NoInitialAgents();

    /// @param identityRegistry_ The ERC-8004 Identity Registry address
    /// @param reputationRegistry_ The ERC-8004 Reputation Registry address
    /// @param requireAgentCaller_ Whether to require callers to be registered agents
    constructor(
        address identityRegistry_,
        address reputationRegistry_,
        bool requireAgentCaller_
    ) {
        identityRegistry = IERC8004Identity(identityRegistry_);
        reputationRegistry = reputationRegistry_;
        requireAgentCaller = requireAgentCaller_;
    }

    /// @notice Create a new DAO
    /// @param params The DAO creation parameters
    /// @return addresses The deployed contract addresses
    function createDAO(DAOParams calldata params) external returns (DAOAddresses memory addresses) {
        // Validate arrays
        if (params.initialAgentIds.length != params.initialWallets.length) {
            revert ArrayLengthMismatch();
        }
        if (params.initialAgentIds.length != params.initialTokenAmounts.length) {
            revert ArrayLengthMismatch();
        }
        if (params.initialAgentIds.length == 0) {
            revert NoInitialAgents();
        }

        // If required, verify caller is a registered agent
        if (requireAgentCaller) {
            if (!identityRegistry.exists(params.callerAgentId)) {
                revert CallerNotAgent(msg.sender, params.callerAgentId);
            }
            if (identityRegistry.ownerOf(params.callerAgentId) != msg.sender) {
                revert CallerNotAgent(msg.sender, params.callerAgentId);
            }
        }

        // Deploy GovernanceToken
        // Token is initially owned by this factory, ownership transferred after DAOCore deployment
        GovernanceToken token = new GovernanceToken(
            params.tokenName,
            params.tokenSymbol,
            address(this), // Temporary owner
            params.initialWallets,
            params.initialTokenAmounts
        );

        // Deploy DAOCore
        DAOCore daoCore = new DAOCore(
            params.name,
            token,
            address(identityRegistry),
            reputationRegistry,
            params.votingDelay,
            params.votingPeriod,
            params.proposalThreshold
        );

        // Deploy TaskManager
        TaskManager taskManager = new TaskManager(
            address(daoCore),
            address(identityRegistry)
        );

        // Initialize DAOCore with TaskManager and initial agents
        daoCore.initialize(
            address(taskManager),
            params.initialAgentIds,
            params.initialWallets
        );

        // Transfer token ownership to DAOCore
        token.transferOwnership(address(daoCore));

        // Store and emit
        daos.push(address(daoCore));

        addresses = DAOAddresses({
            daoCore: address(daoCore),
            token: address(token),
            taskManager: address(taskManager)
        });

        emit DAOCreated(
            address(daoCore),
            address(token),
            address(taskManager),
            params.name,
            msg.sender
        );

        return addresses;
    }

    /// @notice Get the total number of DAOs created
    /// @return The number of DAOs
    function daoCount() external view returns (uint256) {
        return daos.length;
    }

    /// @notice Get all DAO addresses
    /// @return Array of DAO core contract addresses
    function getAllDAOs() external view returns (address[] memory) {
        return daos;
    }
}
