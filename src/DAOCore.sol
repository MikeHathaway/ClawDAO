// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Governor} from "@openzeppelin/contracts/governance/Governor.sol";
import {GovernorSettings} from "@openzeppelin/contracts/governance/extensions/GovernorSettings.sol";
import {GovernorCountingSimple} from "@openzeppelin/contracts/governance/extensions/GovernorCountingSimple.sol";
import {GovernorVotes} from "@openzeppelin/contracts/governance/extensions/GovernorVotes.sol";
import {IVotes} from "@openzeppelin/contracts/governance/utils/IVotes.sol";
import {IERC8004Identity} from "./interfaces/IERC8004Identity.sol";
import {IERC8004Reputation} from "./interfaces/IERC8004Reputation.sol";
import {GovernanceToken} from "./GovernanceToken.sol";

/// @title DAOCore
/// @notice Governor-based DAO with ERC-8004 agent authorization
/// @dev Manages agent authorization, token minting proposals, and task coordination
contract DAOCore is Governor, GovernorSettings, GovernorCountingSimple, GovernorVotes {
    /// @notice The governance token (stored separately for minting access)
    GovernanceToken private _govToken;

    /// @notice The TaskManager contract
    address private _taskManager;

    /// @notice The ERC-8004 Identity Registry
    IERC8004Identity private _identityRegistry;

    /// @notice The ERC-8004 Reputation Registry
    IERC8004Reputation private _reputationRegistry;

    /// @notice Mapping of agent ID to authorization status
    mapping(uint256 => bool) private _authorizedAgents;

    /// @notice Mapping of wallet address to agent ID
    mapping(address => uint256) private _walletToAgent;

    /// @notice Mapping of agent ID to wallet address
    mapping(uint256 => address) private _agentToWallet;

    /// @notice Minimum reputation score required for certain actions (optional)
    int128 public minReputationScore;

    /// @notice Emitted when an agent is authorized
    event AgentAuthorized(uint256 indexed agentId, address indexed wallet);

    /// @notice Emitted when an agent is revoked
    event AgentRevoked(uint256 indexed agentId, address indexed wallet);

    /// @notice Emitted when tokens are minted via governance
    event TokensMinted(address[] recipients, uint256[] amounts, uint256 totalMinted);

    /// @notice Error thrown when arrays have mismatched lengths
    error ArrayLengthMismatch();

    /// @notice Error thrown when agent is already authorized
    error AgentAlreadyAuthorized(uint256 agentId);

    /// @notice Error thrown when agent is not authorized
    error AgentNotAuthorized(uint256 agentId);

    /// @notice Error thrown when wallet is already registered to an agent
    error WalletAlreadyRegistered(address wallet);

    /// @notice Error thrown when agent verification fails
    error AgentVerificationFailed(uint256 agentId, address wallet);

    /// @notice Error thrown when minting would exceed supply cap
    error MintExceedsSupply(uint256 requested, uint256 available);

    /// @param name_ The name of the Governor
    /// @param token_ The governance token
    /// @param identityRegistry_ The ERC-8004 Identity Registry
    /// @param reputationRegistry_ The ERC-8004 Reputation Registry
    /// @param votingDelay_ Delay before voting starts (in blocks)
    /// @param votingPeriod_ How long voting lasts (in blocks)
    /// @param proposalThreshold_ Minimum tokens needed to create proposal
    constructor(
        string memory name_,
        GovernanceToken token_,
        address identityRegistry_,
        address reputationRegistry_,
        uint48 votingDelay_,
        uint32 votingPeriod_,
        uint256 proposalThreshold_
    )
        Governor(name_)
        GovernorSettings(votingDelay_, votingPeriod_, proposalThreshold_)
        GovernorVotes(IVotes(address(token_)))
    {
        _govToken = token_;
        _identityRegistry = IERC8004Identity(identityRegistry_);
        _reputationRegistry = IERC8004Reputation(reputationRegistry_);
    }

    /// @notice Initialize the DAO with initial agents
    /// @dev Called once after deployment by the factory
    /// @param taskManager_ The TaskManager contract address
    /// @param agentIds Array of initial agent IDs
    /// @param wallets Array of initial agent wallets
    function initialize(
        address taskManager_,
        uint256[] calldata agentIds,
        address[] calldata wallets
    ) external {
        require(_taskManager == address(0), "Already initialized");
        require(agentIds.length == wallets.length, "Array length mismatch");

        _taskManager = taskManager_;

        for (uint256 i = 0; i < agentIds.length; i++) {
            _authorizeAgentInternal(agentIds[i], wallets[i]);
        }
    }

    /// @notice Check if an agent is authorized
    /// @param agentId The agent's ERC-8004 ID
    /// @return True if authorized
    function isAuthorizedAgent(uint256 agentId) external view returns (bool) {
        return _authorizedAgents[agentId];
    }

    /// @notice Get the agent ID for a wallet
    /// @param wallet The wallet address
    /// @return The agent ID (0 if not registered)
    function getAgentId(address wallet) external view returns (uint256) {
        return _walletToAgent[wallet];
    }

    /// @notice Get the wallet for an agent ID
    /// @param agentId The agent's ERC-8004 ID
    /// @return The wallet address (address(0) if not registered)
    function getAgentWallet(uint256 agentId) external view returns (address) {
        return _agentToWallet[agentId];
    }

    /// @notice Authorize a new agent (only via governance)
    /// @param agentId The agent's ERC-8004 ID
    /// @param wallet The agent's wallet address
    function authorizeAgent(uint256 agentId, address wallet) external onlyGovernance {
        _authorizeAgentInternal(agentId, wallet);
    }

    /// @notice Revoke an agent's authorization (only via governance)
    /// @param agentId The agent's ERC-8004 ID
    function revokeAgent(uint256 agentId) external onlyGovernance {
        if (!_authorizedAgents[agentId]) revert AgentNotAuthorized(agentId);

        address wallet = _agentToWallet[agentId];
        _authorizedAgents[agentId] = false;
        _walletToAgent[wallet] = 0;
        _agentToWallet[agentId] = address(0);

        emit AgentRevoked(agentId, wallet);
    }

    /// @notice Mint governance tokens (only via governance)
    /// @param recipients Array of recipient addresses
    /// @param amounts Array of amounts to mint
    function executeMint(address[] calldata recipients, uint256[] calldata amounts) external onlyGovernance {
        if (recipients.length != amounts.length) revert ArrayLengthMismatch();

        // Calculate total mint amount first
        uint256 totalMint = 0;
        for (uint256 i = 0; i < amounts.length; i++) {
            totalMint += amounts[i];
        }

        // Check supply cap BEFORE minting
        uint256 available = _govToken.MAX_SUPPLY() - _govToken.totalSupply();
        if (totalMint > available) revert MintExceedsSupply(totalMint, available);

        // Now mint
        for (uint256 i = 0; i < recipients.length; i++) {
            if (amounts[i] > 0) {
                _govToken.mint(recipients[i], amounts[i]);
            }
        }

        emit TokensMinted(recipients, amounts, totalMint);
    }

    /// @notice Set the minimum reputation score for certain actions
    /// @param score The minimum score
    function setMinReputationScore(int128 score) external onlyGovernance {
        minReputationScore = score;
    }

    /// @notice Get the governance token address
    /// @return The token contract address
    function governanceToken() external view returns (address) {
        return address(_govToken);
    }

    /// @notice Get the task manager address
    /// @return The TaskManager contract address
    function taskManager() external view returns (address) {
        return _taskManager;
    }

    /// @notice Get the identity registry address
    /// @return The ERC-8004 Identity Registry address
    function identityRegistry() external view returns (address) {
        return address(_identityRegistry);
    }

    /// @notice Get the reputation registry address
    /// @return The ERC-8004 Reputation Registry address
    function reputationRegistry() external view returns (address) {
        return address(_reputationRegistry);
    }

    /// @notice Internal function to authorize an agent
    function _authorizeAgentInternal(uint256 agentId, address wallet) internal {
        if (_authorizedAgents[agentId]) revert AgentAlreadyAuthorized(agentId);
        if (_walletToAgent[wallet] != 0) revert WalletAlreadyRegistered(wallet);

        // Verify the wallet owns the agent ID in the identity registry
        if (!_identityRegistry.exists(agentId)) revert AgentVerificationFailed(agentId, wallet);
        if (_identityRegistry.ownerOf(agentId) != wallet) revert AgentVerificationFailed(agentId, wallet);

        _authorizedAgents[agentId] = true;
        _walletToAgent[wallet] = agentId;
        _agentToWallet[agentId] = wallet;

        emit AgentAuthorized(agentId, wallet);
    }

    // Required Governor overrides

    function votingDelay() public view override(Governor, GovernorSettings) returns (uint256) {
        return super.votingDelay();
    }

    function votingPeriod() public view override(Governor, GovernorSettings) returns (uint256) {
        return super.votingPeriod();
    }

    function proposalThreshold() public view override(Governor, GovernorSettings) returns (uint256) {
        return super.proposalThreshold();
    }

    function quorum(uint256 blockNumber) public view override returns (uint256) {
        // 4% of total supply at the given block
        return _govToken.getPastTotalSupply(blockNumber) * 4 / 100;
    }
}
