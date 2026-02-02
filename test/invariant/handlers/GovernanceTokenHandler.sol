// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {GovernanceToken} from "../../../src/GovernanceToken.sol";

/// @title GovernanceTokenHandler
/// @notice Handler contract for GovernanceToken invariant testing
/// @dev Exposes bounded actions that the fuzzer can call
contract GovernanceTokenHandler is Test {
    GovernanceToken public token;
    address public owner;

    // Ghost variables for tracking state
    uint256 public ghost_mintedTotal;
    uint256 public ghost_transferCount;
    address[] public actors;
    mapping(address => bool) public isActor;

    // Bounded constants
    uint256 public constant MAX_MINT_AMOUNT = 10_000 ether;
    uint256 public constant MAX_ACTORS = 10;

    constructor(GovernanceToken _token, address _owner) {
        token = _token;
        owner = _owner;
        _addActor(_owner);
    }

    /// @notice Mint tokens (bounded)
    function mint(uint256 actorSeed, uint256 amount) external {
        address to = _getActor(actorSeed);
        amount = bound(amount, 0, MAX_MINT_AMOUNT);

        // Check if mint would exceed supply
        uint256 available = token.MAX_SUPPLY() - token.totalSupply();
        if (amount > available) {
            amount = available;
        }

        if (amount == 0) return;

        vm.prank(owner);
        token.mint(to, amount);

        ghost_mintedTotal += amount;
    }

    /// @notice Transfer tokens between actors
    function transfer(uint256 fromSeed, uint256 toSeed, uint256 amount) external {
        address from = _getActor(fromSeed);
        address to = _getActor(toSeed);

        uint256 balance = token.balanceOf(from);
        amount = bound(amount, 0, balance);

        if (amount == 0 || from == to) return;

        vm.prank(from);
        token.transfer(to, amount);

        ghost_transferCount++;
    }

    /// @notice Delegate voting power
    function delegate(uint256 fromSeed, uint256 toSeed) external {
        address from = _getActor(fromSeed);
        address to = _getActor(toSeed);

        vm.prank(from);
        token.delegate(to);
    }

    /// @notice Add a new actor
    function addActor(address actor) external {
        _addActor(actor);
    }

    function _addActor(address actor) internal {
        if (!isActor[actor] && actors.length < MAX_ACTORS && actor != address(0)) {
            actors.push(actor);
            isActor[actor] = true;
        }
    }

    function _getActor(uint256 seed) internal view returns (address) {
        if (actors.length == 0) return owner;
        return actors[seed % actors.length];
    }

    function getActorCount() external view returns (uint256) {
        return actors.length;
    }

    function getActors() external view returns (address[] memory) {
        return actors;
    }
}
