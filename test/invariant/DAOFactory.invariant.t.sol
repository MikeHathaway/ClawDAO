// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {DAOFactory} from "../../src/DAOFactory.sol";
import {DAOCore} from "../../src/DAOCore.sol";
import {GovernanceToken} from "../../src/GovernanceToken.sol";
import {DAOFactoryHandler} from "./handlers/DAOFactoryHandler.sol";

/// @title DAOFactoryInvariantTest
/// @notice Invariant tests for DAOFactory
/// @dev Tests the following invariants:
///   INV-F1: daoCount() equals daos.length
///   INV-F2: All DAO addresses in array are non-zero
///   INV-F3: Registry addresses are immutable
contract DAOFactoryInvariantTest is StdInvariant, Test {
    DAOFactoryHandler public handler;
    DAOFactory public factory;

    function setUp() public {
        handler = new DAOFactoryHandler();
        factory = handler.factory();

        targetContract(address(handler));
        excludeContract(address(factory));
        excludeContract(address(handler.identityRegistry()));
        excludeContract(address(handler.reputationRegistry()));
    }

    /// @notice INV-F1: daoCount() equals daos array length
    function invariant_daoCountEqualsArrayLength() public view {
        uint256 daoCount = factory.daoCount();

        // Verify by accessing each index
        for (uint256 i = 0; i < daoCount; i++) {
            // This should not revert if array length matches daoCount
            factory.daos(i);
        }

        // Verify getAllDAOs returns same length
        address[] memory allDAOs = factory.getAllDAOs();
        assertEq(
            allDAOs.length,
            daoCount,
            "INV-F1: daoCount doesn't match getAllDAOs length"
        );

        // Verify ghost variable matches
        assertEq(
            handler.ghost_daosCreated(),
            daoCount,
            "INV-F1: ghost_daosCreated doesn't match daoCount"
        );
    }

    /// @notice INV-F2: All DAO addresses in array are non-zero
    function invariant_allDAOAddressesNonZero() public view {
        uint256 daoCount = factory.daoCount();

        for (uint256 i = 0; i < daoCount; i++) {
            address dao = factory.daos(i);
            assertTrue(
                dao != address(0),
                "INV-F2: DAO address is zero"
            );
        }
    }

    /// @notice INV-F3: Registry addresses are immutable
    function invariant_registryAddressesImmutable() public view {
        assertEq(
            address(factory.identityRegistry()),
            handler.ghost_lastRegistryIdentity(),
            "INV-F3: Identity registry changed"
        );

        assertEq(
            factory.reputationRegistry(),
            handler.ghost_lastRegistryReputation(),
            "INV-F3: Reputation registry changed"
        );
    }

    /// @notice Additional: Each created DAO has valid token ownership
    function invariant_daoOwnsItsToken() public view {
        uint256 daoCount = factory.daoCount();

        for (uint256 i = 0; i < daoCount; i++) {
            address daoAddr = factory.daos(i);
            DAOCore dao = DAOCore(payable(daoAddr));

            address tokenAddr = dao.governanceToken();
            GovernanceToken token = GovernanceToken(tokenAddr);

            assertEq(
                token.owner(),
                daoAddr,
                "DAO doesn't own its token"
            );
        }
    }

    /// @notice Additional: Each created DAO has initialized TaskManager
    function invariant_daoHasTaskManager() public view {
        uint256 daoCount = factory.daoCount();

        for (uint256 i = 0; i < daoCount; i++) {
            address daoAddr = factory.daos(i);
            DAOCore dao = DAOCore(payable(daoAddr));

            assertTrue(
                dao.taskManager() != address(0),
                "DAO has no TaskManager"
            );
        }
    }

    /// @notice Call summary
    function invariant_callSummary() public view {
        assertTrue(true);
    }
}
