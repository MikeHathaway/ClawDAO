// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {DAOCore} from "../../src/DAOCore.sol";
import {GovernanceToken} from "../../src/GovernanceToken.sol";
import {DAOCoreHandler} from "./handlers/DAOCoreHandler.sol";

/// @title DAOCoreInvariantTest
/// @notice Invariant tests for DAOCore
/// @dev Tests the following invariants:
///   INV-DC1: Authorized agents have bidirectional wallet mapping
///   INV-DC2: Each wallet maps to at most one agent
///   INV-DC3: Token ownership remains with DAOCore after initialization
///   INV-DC4: TaskManager address is immutable after initialization
contract DAOCoreInvariantTest is StdInvariant, Test {
    DAOCoreHandler public handler;
    DAOCore public daoCore;
    GovernanceToken public token;

    function setUp() public {
        handler = new DAOCoreHandler();
        daoCore = handler.daoCore();
        token = handler.token();

        targetContract(address(handler));
        excludeContract(address(daoCore));
        excludeContract(address(token));
        excludeContract(address(handler.taskManager()));
        excludeContract(address(handler.identityRegistry()));
        excludeContract(address(handler.reputationRegistry()));
    }

    /// @notice INV-DC1: Authorized agents have bidirectional wallet mapping
    function invariant_authorizedAgentsHaveBidirectionalMapping() public view {
        uint256 agentCount = handler.getAuthorizedAgentCount();

        for (uint256 i = 0; i < agentCount; i++) {
            uint256 agentId = handler.getAuthorizedAgentIdAt(i);

            // If agent is authorized, check bidirectional mapping
            if (daoCore.isAuthorizedAgent(agentId)) {
                address wallet = daoCore.getAgentWallet(agentId);

                // Wallet should map back to agentId
                if (wallet != address(0)) {
                    assertEq(
                        daoCore.getAgentId(wallet),
                        agentId,
                        "INV-DC1: Wallet doesn't map back to agentId"
                    );
                }
            }
        }
    }

    /// @notice INV-DC2: Each wallet maps to at most one agent
    function invariant_walletMapsToAtMostOneAgent() public view {
        uint256 agentCount = handler.getRegisteredAgentCount();

        for (uint256 i = 0; i < agentCount; i++) {
            address wallet = handler.getRegisteredAgentAt(i);
            uint256 agentId = daoCore.getAgentId(wallet);

            // If wallet has an agent, verify the mapping is consistent
            if (agentId != 0) {
                // The agent's wallet should be this wallet
                address mappedWallet = daoCore.getAgentWallet(agentId);
                assertEq(
                    mappedWallet,
                    wallet,
                    "INV-DC2: Agent wallet mapping inconsistent"
                );
            }
        }
    }

    /// @notice INV-DC3: Token ownership remains with DAOCore
    function invariant_tokenOwnershipRemainsWithDAOCore() public view {
        assertEq(
            token.owner(),
            address(daoCore),
            "INV-DC3: Token ownership changed from DAOCore"
        );
    }

    /// @notice INV-DC4: TaskManager address is immutable after initialization
    function invariant_taskManagerImmutable() public view {
        assertEq(
            daoCore.taskManager(),
            handler.ghost_initialTaskManager(),
            "INV-DC4: TaskManager address changed"
        );
    }

    /// @notice Additional: Token total supply respects MAX_SUPPLY
    function invariant_tokenSupplyRespected() public view {
        assertLe(
            token.totalSupply(),
            token.MAX_SUPPLY(),
            "Token supply exceeds MAX_SUPPLY"
        );
    }

    /// @notice Additional: Registry addresses are consistent
    function invariant_registryAddressesConsistent() public view {
        assertEq(
            daoCore.identityRegistry(),
            address(handler.identityRegistry()),
            "Identity registry mismatch"
        );

        assertEq(
            daoCore.reputationRegistry(),
            address(handler.reputationRegistry()),
            "Reputation registry mismatch"
        );
    }

    /// @notice Call summary
    function invariant_callSummary() public view {
        assertTrue(true);
    }
}
