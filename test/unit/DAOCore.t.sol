// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {DAOCore} from "../../src/DAOCore.sol";
import {GovernanceToken} from "../../src/GovernanceToken.sol";
import {TaskManager} from "../../src/TaskManager.sol";
import {MockIdentityRegistry} from "../mocks/MockIdentityRegistry.sol";
import {MockReputationRegistry} from "../mocks/MockReputationRegistry.sol";
import {IGovernor} from "@openzeppelin/contracts/governance/IGovernor.sol";

contract DAOCoreTest is Test {
    DAOCore public daoCore;
    GovernanceToken public token;
    TaskManager public taskManager;
    MockIdentityRegistry public identityRegistry;
    MockReputationRegistry public reputationRegistry;

    address public agent1;
    address public agent2;
    address public agent3;
    uint256 public constant AGENT1_ID = 1;
    uint256 public constant AGENT2_ID = 2;
    uint256 public constant AGENT3_ID = 3;

    uint48 public constant VOTING_DELAY = 1; // 1 block
    uint32 public constant VOTING_PERIOD = 50; // 50 blocks
    uint256 public constant PROPOSAL_THRESHOLD = 0; // No minimum to propose

    function setUp() public {
        agent1 = makeAddr("agent1");
        agent2 = makeAddr("agent2");
        agent3 = makeAddr("agent3");

        // Deploy mocks
        identityRegistry = new MockIdentityRegistry();
        reputationRegistry = new MockReputationRegistry();

        // Register agents
        identityRegistry.registerAgent(AGENT1_ID, agent1);
        identityRegistry.registerAgent(AGENT2_ID, agent2);
        identityRegistry.registerAgent(AGENT3_ID, agent3);

        // Set reputations
        reputationRegistry.setReputation(AGENT1_ID, 100, 10);
        reputationRegistry.setReputation(AGENT2_ID, 50, 5);

        // Deploy token with initial distribution
        address[] memory recipients = new address[](2);
        recipients[0] = agent1;
        recipients[1] = agent2;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = 100_000 ether;
        amounts[1] = 100_000 ether;

        token = new GovernanceToken(
            "DAO Token",
            "DAO",
            address(this), // Temporary owner
            recipients,
            amounts
        );

        // Deploy DAOCore
        daoCore = new DAOCore(
            "Test DAO",
            token,
            address(identityRegistry),
            address(reputationRegistry),
            VOTING_DELAY,
            VOTING_PERIOD,
            PROPOSAL_THRESHOLD
        );

        // Deploy TaskManager
        taskManager = new TaskManager(address(daoCore), address(identityRegistry));

        // Initialize with agents
        uint256[] memory agentIds = new uint256[](2);
        agentIds[0] = AGENT1_ID;
        agentIds[1] = AGENT2_ID;

        address[] memory wallets = new address[](2);
        wallets[0] = agent1;
        wallets[1] = agent2;

        daoCore.initialize(address(taskManager), agentIds, wallets);

        // Transfer token ownership to DAOCore
        token.transferOwnership(address(daoCore));

        // Delegate voting power
        vm.prank(agent1);
        token.delegate(agent1);

        vm.prank(agent2);
        token.delegate(agent2);

        // Move forward to enable voting
        vm.roll(block.number + 1);
    }

    function test_InitialState() public view {
        assertEq(daoCore.governanceToken(), address(token));
        assertEq(daoCore.taskManager(), address(taskManager));
        assertEq(daoCore.identityRegistry(), address(identityRegistry));
        assertEq(daoCore.reputationRegistry(), address(reputationRegistry));
    }

    function test_InitialAgentsAuthorized() public view {
        assertTrue(daoCore.isAuthorizedAgent(AGENT1_ID));
        assertTrue(daoCore.isAuthorizedAgent(AGENT2_ID));
        assertFalse(daoCore.isAuthorizedAgent(AGENT3_ID));
    }

    function test_WalletToAgentMapping() public view {
        assertEq(daoCore.getAgentId(agent1), AGENT1_ID);
        assertEq(daoCore.getAgentId(agent2), AGENT2_ID);
        assertEq(daoCore.getAgentId(agent3), 0);
    }

    function test_AgentToWalletMapping() public view {
        assertEq(daoCore.getAgentWallet(AGENT1_ID), agent1);
        assertEq(daoCore.getAgentWallet(AGENT2_ID), agent2);
        assertEq(daoCore.getAgentWallet(AGENT3_ID), address(0));
    }

    function test_Initialize_RevertsIfAlreadyInitialized() public {
        uint256[] memory agentIds = new uint256[](1);
        agentIds[0] = AGENT3_ID;

        address[] memory wallets = new address[](1);
        wallets[0] = agent3;

        vm.expectRevert("Already initialized");
        daoCore.initialize(address(taskManager), agentIds, wallets);
    }

    function test_AuthorizeAgent_ViaGovernance() public {
        // Create proposal to authorize agent3
        address[] memory targets = new address[](1);
        targets[0] = address(daoCore);

        uint256[] memory values = new uint256[](1);
        values[0] = 0;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = abi.encodeWithSelector(DAOCore.authorizeAgent.selector, AGENT3_ID, agent3);

        vm.prank(agent1);
        uint256 proposalId = daoCore.propose(targets, values, calldatas, "Authorize agent3");

        // Move to voting period
        vm.roll(block.number + VOTING_DELAY + 1);

        // Vote
        vm.prank(agent1);
        daoCore.castVote(proposalId, 1); // For

        vm.prank(agent2);
        daoCore.castVote(proposalId, 1); // For

        // Move past voting period
        vm.roll(block.number + VOTING_PERIOD + 1);

        // Execute
        daoCore.execute(targets, values, calldatas, keccak256("Authorize agent3"));

        // Verify
        assertTrue(daoCore.isAuthorizedAgent(AGENT3_ID));
        assertEq(daoCore.getAgentId(agent3), AGENT3_ID);
    }

    function test_RevokeAgent_ViaGovernance() public {
        // Create proposal to revoke agent2
        address[] memory targets = new address[](1);
        targets[0] = address(daoCore);

        uint256[] memory values = new uint256[](1);
        values[0] = 0;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = abi.encodeWithSelector(DAOCore.revokeAgent.selector, AGENT2_ID);

        vm.prank(agent1);
        uint256 proposalId = daoCore.propose(targets, values, calldatas, "Revoke agent2");

        vm.roll(block.number + VOTING_DELAY + 1);

        vm.prank(agent1);
        daoCore.castVote(proposalId, 1);

        vm.prank(agent2);
        daoCore.castVote(proposalId, 1);

        vm.roll(block.number + VOTING_PERIOD + 1);

        daoCore.execute(targets, values, calldatas, keccak256("Revoke agent2"));

        assertFalse(daoCore.isAuthorizedAgent(AGENT2_ID));
        assertEq(daoCore.getAgentId(agent2), 0);
    }

    function test_ExecuteMint_ViaGovernance() public {
        address[] memory recipients = new address[](2);
        recipients[0] = agent1;
        recipients[1] = agent3;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = 1000 ether;
        amounts[1] = 2000 ether;

        // Create proposal
        address[] memory targets = new address[](1);
        targets[0] = address(daoCore);

        uint256[] memory values = new uint256[](1);
        values[0] = 0;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = abi.encodeWithSelector(DAOCore.executeMint.selector, recipients, amounts);

        uint256 agent1BalanceBefore = token.balanceOf(agent1);

        vm.prank(agent1);
        uint256 proposalId = daoCore.propose(targets, values, calldatas, "Mint tokens");

        vm.roll(block.number + VOTING_DELAY + 1);

        vm.prank(agent1);
        daoCore.castVote(proposalId, 1);

        vm.prank(agent2);
        daoCore.castVote(proposalId, 1);

        vm.roll(block.number + VOTING_PERIOD + 1);

        daoCore.execute(targets, values, calldatas, keccak256("Mint tokens"));

        // Verify minting
        assertEq(token.balanceOf(agent1), agent1BalanceBefore + 1000 ether);
        assertEq(token.balanceOf(agent3), 2000 ether);
    }

    function test_ExecuteMint_ChecksSupplyBeforeMinting() public {
        // Try to mint more than available supply
        uint256 available = token.MAX_SUPPLY() - token.totalSupply();

        address[] memory recipients = new address[](1);
        recipients[0] = agent1;

        uint256[] memory amounts = new uint256[](1);
        amounts[0] = available + 1;

        address[] memory targets = new address[](1);
        targets[0] = address(daoCore);

        uint256[] memory values = new uint256[](1);
        values[0] = 0;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = abi.encodeWithSelector(DAOCore.executeMint.selector, recipients, amounts);

        vm.prank(agent1);
        uint256 proposalId = daoCore.propose(targets, values, calldatas, "Mint too much");

        vm.roll(block.number + VOTING_DELAY + 1);

        vm.prank(agent1);
        daoCore.castVote(proposalId, 1);

        vm.prank(agent2);
        daoCore.castVote(proposalId, 1);

        vm.roll(block.number + VOTING_PERIOD + 1);

        // Should revert with MintExceedsSupply
        vm.expectRevert(
            abi.encodeWithSelector(DAOCore.MintExceedsSupply.selector, available + 1, available)
        );
        daoCore.execute(targets, values, calldatas, keccak256("Mint too much"));
    }

    function test_DirectCalls_RevertIfNotGovernance() public {
        vm.prank(agent1);
        vm.expectRevert(abi.encodeWithSelector(IGovernor.GovernorOnlyExecutor.selector, agent1));
        daoCore.authorizeAgent(AGENT3_ID, agent3);

        vm.prank(agent1);
        vm.expectRevert(abi.encodeWithSelector(IGovernor.GovernorOnlyExecutor.selector, agent1));
        daoCore.revokeAgent(AGENT2_ID);

        address[] memory recipients = new address[](1);
        recipients[0] = agent1;
        uint256[] memory amounts = new uint256[](1);
        amounts[0] = 1000 ether;

        vm.prank(agent1);
        vm.expectRevert(abi.encodeWithSelector(IGovernor.GovernorOnlyExecutor.selector, agent1));
        daoCore.executeMint(recipients, amounts);
    }

    function test_Quorum() public {
        // Quorum is 4% of total supply
        uint256 totalSupply = token.totalSupply();
        uint256 expectedQuorum = totalSupply * 4 / 100;

        assertEq(daoCore.quorum(block.number - 1), expectedQuorum);
    }

    function test_ProposalLifecycle() public {
        address[] memory targets = new address[](1);
        targets[0] = address(0);

        uint256[] memory values = new uint256[](1);
        values[0] = 0;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = "";

        vm.prank(agent1);
        uint256 proposalId = daoCore.propose(targets, values, calldatas, "Test proposal");

        // Check pending state
        assertEq(uint8(daoCore.state(proposalId)), uint8(IGovernor.ProposalState.Pending));

        // Move to active
        vm.roll(block.number + VOTING_DELAY + 1);
        assertEq(uint8(daoCore.state(proposalId)), uint8(IGovernor.ProposalState.Active));

        // Vote against (to test defeated state)
        vm.prank(agent1);
        daoCore.castVote(proposalId, 0); // Against

        vm.prank(agent2);
        daoCore.castVote(proposalId, 0); // Against

        // Move past voting
        vm.roll(block.number + VOTING_PERIOD + 1);
        assertEq(uint8(daoCore.state(proposalId)), uint8(IGovernor.ProposalState.Defeated));
    }
}
