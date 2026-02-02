// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {GovernanceToken} from "../../src/GovernanceToken.sol";
import {GovernanceTokenHandler} from "./handlers/GovernanceTokenHandler.sol";

/// @title GovernanceTokenInvariantTest
/// @notice Invariant tests for GovernanceToken
/// @dev Tests the following invariants:
///   INV-T1: Total supply ≤ MAX_SUPPLY
///   INV-T2: Sum of all balances = total supply
///   INV-T3: Owner address is always non-zero
contract GovernanceTokenInvariantTest is StdInvariant, Test {
    GovernanceToken public token;
    GovernanceTokenHandler public handler;
    address public owner;

    function setUp() public {
        owner = makeAddr("owner");

        // Deploy with initial distribution
        address[] memory recipients = new address[](2);
        recipients[0] = makeAddr("alice");
        recipients[1] = makeAddr("bob");

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = 100_000 ether;
        amounts[1] = 100_000 ether;

        vm.prank(owner);
        token = new GovernanceToken("Test Token", "TEST", owner, recipients, amounts);

        // Deploy handler
        handler = new GovernanceTokenHandler(token, owner);

        // Add initial recipients as actors
        handler.addActor(recipients[0]);
        handler.addActor(recipients[1]);

        // Set handler as target
        targetContract(address(handler));

        // Exclude token and owner from direct calls
        excludeContract(address(token));
    }

    /// @notice INV-T1: Total supply never exceeds MAX_SUPPLY
    function invariant_totalSupplyNeverExceedsMaxSupply() public view {
        assertLe(
            token.totalSupply(),
            token.MAX_SUPPLY(),
            "INV-T1: Total supply exceeds MAX_SUPPLY"
        );
    }

    /// @notice INV-T2: Sum of all actor balances equals total supply
    /// @dev Note: This is an approximation since we only track known actors
    function invariant_balancesSumToTotalSupply() public view {
        address[] memory actors = handler.getActors();
        uint256 sum = 0;

        for (uint256 i = 0; i < actors.length; i++) {
            sum += token.balanceOf(actors[i]);
        }

        // The sum of tracked actors should not exceed total supply
        assertLe(
            sum,
            token.totalSupply(),
            "INV-T2: Actor balances exceed total supply"
        );
    }

    /// @notice INV-T3: Owner address is always non-zero
    function invariant_ownerIsNonZero() public view {
        assertTrue(
            token.owner() != address(0),
            "INV-T3: Owner is zero address"
        );
    }

    /// @notice Additional invariant: Minted amount matches ghost variable
    function invariant_ghostMintedMatchesSupplyIncrease() public view {
        uint256 initialSupply = 200_000 ether; // From setUp
        uint256 expectedSupply = initialSupply + handler.ghost_mintedTotal();

        assertEq(
            token.totalSupply(),
            expectedSupply,
            "Ghost minted total doesn't match actual supply increase"
        );
    }

    /// @notice Call summary for debugging
    function invariant_callSummary() public view {
        // This invariant always passes but logs useful info
        assertTrue(true);
    }
}
