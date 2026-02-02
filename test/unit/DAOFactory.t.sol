// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {DAOFactory} from "../../src/DAOFactory.sol";
import {DAOCore} from "../../src/DAOCore.sol";
import {GovernanceToken} from "../../src/GovernanceToken.sol";
import {TaskManager} from "../../src/TaskManager.sol";
import {MockIdentityRegistry} from "../mocks/MockIdentityRegistry.sol";
import {MockReputationRegistry} from "../mocks/MockReputationRegistry.sol";

contract DAOFactoryTest is Test {
    DAOFactory public factory;
    MockIdentityRegistry public identityRegistry;
    MockReputationRegistry public reputationRegistry;

    address public agent1;
    address public agent2;
    address public nonAgent;
    uint256 public constant AGENT1_ID = 1;
    uint256 public constant AGENT2_ID = 2;

    function setUp() public {
        agent1 = makeAddr("agent1");
        agent2 = makeAddr("agent2");
        nonAgent = makeAddr("nonAgent");

        // Deploy mocks
        identityRegistry = new MockIdentityRegistry();
        reputationRegistry = new MockReputationRegistry();

        // Register agents
        identityRegistry.registerAgent(AGENT1_ID, agent1);
        identityRegistry.registerAgent(AGENT2_ID, agent2);

        // Deploy factory with requireAgentCaller = true
        factory = new DAOFactory(
            address(identityRegistry),
            address(reputationRegistry),
            true
        );
    }

    function _createDefaultParams() internal view returns (DAOFactory.DAOParams memory) {
        uint256[] memory agentIds = new uint256[](2);
        agentIds[0] = AGENT1_ID;
        agentIds[1] = AGENT2_ID;

        address[] memory wallets = new address[](2);
        wallets[0] = agent1;
        wallets[1] = agent2;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = 100_000 ether;
        amounts[1] = 100_000 ether;

        return DAOFactory.DAOParams({
            name: "Test DAO",
            tokenName: "Test Token",
            tokenSymbol: "TEST",
            callerAgentId: AGENT1_ID,
            initialAgentIds: agentIds,
            initialWallets: wallets,
            initialTokenAmounts: amounts,
            votingDelay: 1,
            votingPeriod: 50,
            proposalThreshold: 0
        });
    }

    function test_CreateDAO() public {
        DAOFactory.DAOParams memory params = _createDefaultParams();

        vm.prank(agent1);
        DAOFactory.DAOAddresses memory addresses = factory.createDAO(params);

        // Verify addresses are non-zero
        assertTrue(addresses.daoCore != address(0));
        assertTrue(addresses.token != address(0));
        assertTrue(addresses.taskManager != address(0));

        // Verify token setup
        GovernanceToken token = GovernanceToken(addresses.token);
        assertEq(token.name(), "Test Token");
        assertEq(token.symbol(), "TEST");
        assertEq(token.balanceOf(agent1), 100_000 ether);
        assertEq(token.balanceOf(agent2), 100_000 ether);
        assertEq(token.owner(), addresses.daoCore);

        // Verify DAOCore setup
        DAOCore daoCore = DAOCore(payable(addresses.daoCore));
        assertEq(daoCore.governanceToken(), addresses.token);
        assertEq(daoCore.taskManager(), addresses.taskManager);
        assertTrue(daoCore.isAuthorizedAgent(AGENT1_ID));
        assertTrue(daoCore.isAuthorizedAgent(AGENT2_ID));

        // Verify TaskManager setup
        TaskManager taskManager = TaskManager(payable(addresses.taskManager));
        assertEq(taskManager.daoCore(), addresses.daoCore);

        // Verify factory tracking
        assertEq(factory.daoCount(), 1);
        assertEq(factory.daos(0), addresses.daoCore);
    }

    function test_CreateDAO_EmitsEvent() public {
        DAOFactory.DAOParams memory params = _createDefaultParams();

        vm.prank(agent1);
        vm.expectEmit(false, false, false, false); // We don't know addresses yet
        emit DAOFactory.DAOCreated(address(0), address(0), address(0), "Test DAO", agent1);
        factory.createDAO(params);
    }

    function test_CreateDAO_RevertsIfNotAgent() public {
        DAOFactory.DAOParams memory params = _createDefaultParams();
        params.callerAgentId = 999; // Non-existent agent

        vm.prank(nonAgent);
        vm.expectRevert(
            abi.encodeWithSelector(DAOFactory.CallerNotAgent.selector, nonAgent, 999)
        );
        factory.createDAO(params);
    }

    function test_CreateDAO_RevertsIfWrongAgentOwner() public {
        DAOFactory.DAOParams memory params = _createDefaultParams();
        // Agent2 tries to create with Agent1's ID
        params.callerAgentId = AGENT1_ID;

        vm.prank(agent2);
        vm.expectRevert(
            abi.encodeWithSelector(DAOFactory.CallerNotAgent.selector, agent2, AGENT1_ID)
        );
        factory.createDAO(params);
    }

    function test_CreateDAO_AllowsNonAgentWhenNotRequired() public {
        // Deploy factory without requireAgentCaller
        DAOFactory openFactory = new DAOFactory(
            address(identityRegistry),
            address(reputationRegistry),
            false
        );

        DAOFactory.DAOParams memory params = _createDefaultParams();
        params.callerAgentId = 0; // Not needed

        vm.prank(nonAgent);
        DAOFactory.DAOAddresses memory addresses = openFactory.createDAO(params);

        assertTrue(addresses.daoCore != address(0));
    }

    function test_CreateDAO_RevertsIfArrayMismatch() public {
        uint256[] memory agentIds = new uint256[](2);
        agentIds[0] = AGENT1_ID;
        agentIds[1] = AGENT2_ID;

        address[] memory wallets = new address[](1); // Mismatched length
        wallets[0] = agent1;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = 100_000 ether;
        amounts[1] = 100_000 ether;

        DAOFactory.DAOParams memory params = DAOFactory.DAOParams({
            name: "Test DAO",
            tokenName: "Test Token",
            tokenSymbol: "TEST",
            callerAgentId: AGENT1_ID,
            initialAgentIds: agentIds,
            initialWallets: wallets,
            initialTokenAmounts: amounts,
            votingDelay: 1,
            votingPeriod: 50,
            proposalThreshold: 0
        });

        vm.prank(agent1);
        vm.expectRevert(DAOFactory.ArrayLengthMismatch.selector);
        factory.createDAO(params);
    }

    function test_CreateDAO_RevertsIfNoInitialAgents() public {
        uint256[] memory agentIds = new uint256[](0);
        address[] memory wallets = new address[](0);
        uint256[] memory amounts = new uint256[](0);

        DAOFactory.DAOParams memory params = DAOFactory.DAOParams({
            name: "Test DAO",
            tokenName: "Test Token",
            tokenSymbol: "TEST",
            callerAgentId: AGENT1_ID,
            initialAgentIds: agentIds,
            initialWallets: wallets,
            initialTokenAmounts: amounts,
            votingDelay: 1,
            votingPeriod: 50,
            proposalThreshold: 0
        });

        vm.prank(agent1);
        vm.expectRevert(DAOFactory.NoInitialAgents.selector);
        factory.createDAO(params);
    }

    function test_CreateMultipleDAOs() public {
        DAOFactory.DAOParams memory params = _createDefaultParams();

        vm.prank(agent1);
        DAOFactory.DAOAddresses memory dao1 = factory.createDAO(params);

        params.name = "Test DAO 2";
        params.tokenName = "Test Token 2";
        params.tokenSymbol = "TEST2";

        vm.prank(agent2);
        params.callerAgentId = AGENT2_ID;
        DAOFactory.DAOAddresses memory dao2 = factory.createDAO(params);

        assertEq(factory.daoCount(), 2);
        assertTrue(dao1.daoCore != dao2.daoCore);
        assertTrue(dao1.token != dao2.token);
    }

    function test_GetAllDAOs() public {
        DAOFactory.DAOParams memory params = _createDefaultParams();

        vm.prank(agent1);
        factory.createDAO(params);

        params.name = "Test DAO 2";
        vm.prank(agent1);
        factory.createDAO(params);

        address[] memory allDAOs = factory.getAllDAOs();
        assertEq(allDAOs.length, 2);
    }
}
