// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {DAOFactory} from "../../src/DAOFactory.sol";
import {DAOCore} from "../../src/DAOCore.sol";
import {GovernanceToken} from "../../src/GovernanceToken.sol";
import {TaskManager} from "../../src/TaskManager.sol";

/// @title DAOFactoryForkTest
/// @notice Integration tests that run against forked mainnet/testnet with real ERC-8004 registries
/// @dev To run: forge test --match-path "test/integration/*" --fork-url $RPC_URL
///
/// Required environment variables:
/// - RPC_URL: The RPC endpoint to fork from
/// - IDENTITY_REGISTRY: Address of deployed ERC-8004 Identity Registry
/// - REPUTATION_REGISTRY: Address of deployed ERC-8004 Reputation Registry
/// - TEST_AGENT_ID: A valid agent ID in the registry
/// - TEST_AGENT_WALLET: The wallet that owns the test agent
///
/// Example:
/// ```
/// export RPC_URL="https://mainnet.base.org"
/// export IDENTITY_REGISTRY="0x..."
/// export REPUTATION_REGISTRY="0x..."
/// export TEST_AGENT_ID="123"
/// export TEST_AGENT_WALLET="0x..."
/// forge test --match-path "test/integration/*" --fork-url $RPC_URL
/// ```
contract DAOFactoryForkTest is Test {
    DAOFactory public factory;

    address public identityRegistry;
    address public reputationRegistry;
    uint256 public testAgentId;
    address public testAgentWallet;

    function setUp() public {
        // Skip if not running as fork test
        if (block.chainid == 31337) {
            // Local anvil chain - skip fork tests
            return;
        }

        // Load addresses from environment
        identityRegistry = vm.envAddress("IDENTITY_REGISTRY");
        reputationRegistry = vm.envAddress("REPUTATION_REGISTRY");
        testAgentId = vm.envUint("TEST_AGENT_ID");
        testAgentWallet = vm.envAddress("TEST_AGENT_WALLET");

        // Deploy factory against real registries
        factory = new DAOFactory(
            identityRegistry,
            reputationRegistry,
            true // requireAgentCaller
        );
    }

    function test_Fork_CreateDAO() public {
        // Skip if not forked
        if (block.chainid == 31337) {
            console.log("Skipping fork test - run with --fork-url to enable");
            return;
        }

        uint256[] memory agentIds = new uint256[](1);
        agentIds[0] = testAgentId;

        address[] memory wallets = new address[](1);
        wallets[0] = testAgentWallet;

        uint256[] memory amounts = new uint256[](1);
        amounts[0] = 100_000 ether;

        DAOFactory.DAOParams memory params = DAOFactory.DAOParams({
            name: "Fork Test DAO",
            tokenName: "Fork Test Token",
            tokenSymbol: "FORK",
            callerAgentId: testAgentId,
            initialAgentIds: agentIds,
            initialWallets: wallets,
            initialTokenAmounts: amounts,
            votingDelay: 1,
            votingPeriod: 50,
            proposalThreshold: 0
        });

        vm.prank(testAgentWallet);
        DAOFactory.DAOAddresses memory addresses = factory.createDAO(params);

        // Basic verification
        assertTrue(addresses.daoCore != address(0), "DAOCore should be deployed");
        assertTrue(addresses.token != address(0), "Token should be deployed");
        assertTrue(addresses.taskManager != address(0), "TaskManager should be deployed");

        // Verify against real registry
        DAOCore daoCore = DAOCore(payable(addresses.daoCore));
        assertTrue(daoCore.isAuthorizedAgent(testAgentId), "Agent should be authorized");

        console.log("Fork test passed!");
        console.log("DAOCore:", addresses.daoCore);
        console.log("Token:", addresses.token);
        console.log("TaskManager:", addresses.taskManager);
    }

    function test_Fork_VerifyRegistryIntegration() public {
        // Skip if not forked
        if (block.chainid == 31337) {
            console.log("Skipping fork test - run with --fork-url to enable");
            return;
        }

        // Verify we can read from the identity registry
        (bool success, bytes memory data) = identityRegistry.staticcall(
            abi.encodeWithSignature("ownerOf(uint256)", testAgentId)
        );

        assertTrue(success, "Identity registry call should succeed");
        address owner = abi.decode(data, (address));
        assertEq(owner, testAgentWallet, "Owner should match test wallet");

        console.log("Registry integration verified");
        console.log("Agent ID:", testAgentId);
        console.log("Agent wallet:", owner);
    }
}
