// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {DAOFactory} from "../../../src/DAOFactory.sol";
import {DAOCore} from "../../../src/DAOCore.sol";
import {GovernanceToken} from "../../../src/GovernanceToken.sol";
import {MockIdentityRegistry} from "../../mocks/MockIdentityRegistry.sol";
import {MockReputationRegistry} from "../../mocks/MockReputationRegistry.sol";

/// @title DAOFactoryHandler
/// @notice Handler contract for DAOFactory invariant testing
contract DAOFactoryHandler is Test {
    DAOFactory public factory;
    MockIdentityRegistry public identityRegistry;
    MockReputationRegistry public reputationRegistry;

    // Ghost variables
    uint256 public ghost_daosCreated;
    address public ghost_lastRegistryIdentity;
    address public ghost_lastRegistryReputation;

    // Agents
    address[] public agents;
    mapping(address => uint256) public agentIds;
    uint256 public nextAgentId = 1;

    // Created DAOs
    address[] public createdDAOs;

    constructor() {
        identityRegistry = new MockIdentityRegistry();
        reputationRegistry = new MockReputationRegistry();

        factory = new DAOFactory(
            address(identityRegistry),
            address(reputationRegistry),
            true // requireAgentCaller
        );

        ghost_lastRegistryIdentity = address(identityRegistry);
        ghost_lastRegistryReputation = address(reputationRegistry);

        // Create initial agents
        for (uint256 i = 0; i < 5; i++) {
            _createAgent();
        }
    }

    function _createAgent() internal returns (address agent, uint256 agentId) {
        agentId = nextAgentId++;
        agent = makeAddr(string(abi.encodePacked("factoryAgent", agentId)));

        identityRegistry.registerAgent(agentId, agent);
        reputationRegistry.setReputation(agentId, 100, 10);

        agents.push(agent);
        agentIds[agent] = agentId;
    }

    /// @notice Create a new DAO
    function createDAO(uint256 callerSeed, uint256 numAgents) external {
        if (agents.length == 0) return;

        address caller = agents[callerSeed % agents.length];
        uint256 callerAgentId = agentIds[caller];

        numAgents = bound(numAgents, 1, agents.length);

        // Build arrays for initial agents
        uint256[] memory initialAgentIds = new uint256[](numAgents);
        address[] memory initialWallets = new address[](numAgents);
        uint256[] memory initialAmounts = new uint256[](numAgents);

        for (uint256 i = 0; i < numAgents; i++) {
            initialAgentIds[i] = agentIds[agents[i]];
            initialWallets[i] = agents[i];
            initialAmounts[i] = 100_000 ether / numAgents;
        }

        DAOFactory.DAOParams memory params = DAOFactory.DAOParams({
            name: string(abi.encodePacked("DAO", ghost_daosCreated)),
            tokenName: "Test Token",
            tokenSymbol: "TEST",
            callerAgentId: callerAgentId,
            initialAgentIds: initialAgentIds,
            initialWallets: initialWallets,
            initialTokenAmounts: initialAmounts,
            votingDelay: 1,
            votingPeriod: 50,
            proposalThreshold: 0
        });

        vm.prank(caller);
        try factory.createDAO(params) returns (DAOFactory.DAOAddresses memory addresses) {
            createdDAOs.push(addresses.daoCore);
            ghost_daosCreated++;
        } catch {}
    }

    /// @notice Add a new agent
    function addNewAgent() external {
        if (agents.length >= 20) return; // Cap at 20 agents
        _createAgent();
    }

    // View functions
    function getAgentCount() external view returns (uint256) {
        return agents.length;
    }

    function getCreatedDAOCount() external view returns (uint256) {
        return createdDAOs.length;
    }
}
