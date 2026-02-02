// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {DAOCore} from "../../../src/DAOCore.sol";
import {GovernanceToken} from "../../../src/GovernanceToken.sol";
import {TaskManager} from "../../../src/TaskManager.sol";
import {MockIdentityRegistry} from "../../mocks/MockIdentityRegistry.sol";
import {MockReputationRegistry} from "../../mocks/MockReputationRegistry.sol";

/// @title DAOCoreHandler
/// @notice Handler contract for DAOCore invariant testing
contract DAOCoreHandler is Test {
    DAOCore public daoCore;
    GovernanceToken public token;
    TaskManager public taskManager;
    MockIdentityRegistry public identityRegistry;
    MockReputationRegistry public reputationRegistry;

    // Ghost variables
    uint256 public ghost_authorizedAgentCount;
    address public ghost_initialTaskManager;
    address public ghost_initialTokenOwner;

    // Track authorized agents for invariant checking
    uint256[] public authorizedAgentIds;
    mapping(uint256 => bool) public wasEverAuthorized;

    // Registered agents (in identity registry)
    address[] public registeredAgents;
    mapping(address => uint256) public agentIdByWallet;
    uint256 public nextAgentId = 1;

    // Governance execution tracking
    uint256 public ghost_proposalCount;

    constructor() {
        identityRegistry = new MockIdentityRegistry();
        reputationRegistry = new MockReputationRegistry();

        // Create initial agents
        address agent1 = _createRegisteredAgent();
        address agent2 = _createRegisteredAgent();

        // Deploy token
        address[] memory recipients = new address[](2);
        recipients[0] = agent1;
        recipients[1] = agent2;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = 100_000 ether;
        amounts[1] = 100_000 ether;

        token = new GovernanceToken(
            "DAO Token",
            "DAO",
            address(this),
            recipients,
            amounts
        );

        // Deploy DAOCore
        daoCore = new DAOCore(
            "Test DAO",
            token,
            address(identityRegistry),
            address(reputationRegistry),
            1, // votingDelay
            50, // votingPeriod
            0 // proposalThreshold
        );

        // Deploy TaskManager
        taskManager = new TaskManager(address(daoCore), address(identityRegistry));

        // Initialize with agents
        uint256[] memory agentIds = new uint256[](2);
        agentIds[0] = agentIdByWallet[agent1];
        agentIds[1] = agentIdByWallet[agent2];

        address[] memory wallets = new address[](2);
        wallets[0] = agent1;
        wallets[1] = agent2;

        daoCore.initialize(address(taskManager), agentIds, wallets);

        // Transfer token ownership
        token.transferOwnership(address(daoCore));

        // Record ghost state
        ghost_initialTaskManager = address(taskManager);
        ghost_initialTokenOwner = address(daoCore);
        ghost_authorizedAgentCount = 2;

        // Track authorized agents
        authorizedAgentIds.push(agentIds[0]);
        authorizedAgentIds.push(agentIds[1]);
        wasEverAuthorized[agentIds[0]] = true;
        wasEverAuthorized[agentIds[1]] = true;

        // Delegate voting power for governance tests
        vm.prank(agent1);
        token.delegate(agent1);

        vm.prank(agent2);
        token.delegate(agent2);

        vm.roll(block.number + 1);
    }

    function _createRegisteredAgent() internal returns (address agent) {
        uint256 agentId = nextAgentId++;
        agent = makeAddr(string(abi.encodePacked("daoAgent", agentId)));

        identityRegistry.registerAgent(agentId, agent);
        reputationRegistry.setReputation(agentId, 100, 10);

        registeredAgents.push(agent);
        agentIdByWallet[agent] = agentId;
    }

    /// @notice Create a new agent (register in identity registry)
    function createNewAgent() external {
        if (registeredAgents.length >= 20) return;
        _createRegisteredAgent();
    }

    /// @notice Transfer tokens between agents
    function transfer(uint256 fromSeed, uint256 toSeed, uint256 amount) external {
        if (registeredAgents.length < 2) return;

        address from = registeredAgents[fromSeed % registeredAgents.length];
        address to = registeredAgents[toSeed % registeredAgents.length];

        uint256 balance = token.balanceOf(from);
        amount = bound(amount, 0, balance);

        if (amount == 0 || from == to) return;

        vm.prank(from);
        token.transfer(to, amount);
    }

    /// @notice Delegate voting power
    function delegate(uint256 fromSeed, uint256 toSeed) external {
        if (registeredAgents.length < 2) return;

        address from = registeredAgents[fromSeed % registeredAgents.length];
        address to = registeredAgents[toSeed % registeredAgents.length];

        vm.prank(from);
        token.delegate(to);
    }

    /// @notice Warp time forward
    function warpTime(uint256 amount) external {
        amount = bound(amount, 0, 7 days);
        vm.warp(block.timestamp + amount);
    }

    /// @notice Roll block forward
    function rollBlock(uint256 amount) external {
        amount = bound(amount, 0, 1000);
        vm.roll(block.number + amount);
    }

    // View functions for invariant checking
    function getRegisteredAgentCount() external view returns (uint256) {
        return registeredAgents.length;
    }

    function getAuthorizedAgentCount() external view returns (uint256) {
        return authorizedAgentIds.length;
    }

    function getRegisteredAgentAt(uint256 index) external view returns (address) {
        return registeredAgents[index];
    }

    function getAuthorizedAgentIdAt(uint256 index) external view returns (uint256) {
        return authorizedAgentIds[index];
    }
}
