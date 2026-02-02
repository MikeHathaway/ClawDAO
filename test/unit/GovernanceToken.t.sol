// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {GovernanceToken} from "../../src/GovernanceToken.sol";

contract GovernanceTokenTest is Test {
    GovernanceToken public token;
    address public owner;
    address public alice;
    address public bob;

    function setUp() public {
        owner = makeAddr("owner");
        alice = makeAddr("alice");
        bob = makeAddr("bob");

        address[] memory recipients = new address[](2);
        recipients[0] = alice;
        recipients[1] = bob;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = 1000 ether;
        amounts[1] = 2000 ether;

        vm.prank(owner);
        token = new GovernanceToken("Test Token", "TEST", owner, recipients, amounts);
    }

    function test_InitialSupply() public view {
        assertEq(token.totalSupply(), 3000 ether);
        assertEq(token.balanceOf(alice), 1000 ether);
        assertEq(token.balanceOf(bob), 2000 ether);
    }

    function test_MaxSupply() public view {
        assertEq(token.MAX_SUPPLY(), 1_000_000 ether);
    }

    function test_Mint_OnlyOwner() public {
        vm.prank(owner);
        token.mint(alice, 100 ether);
        assertEq(token.balanceOf(alice), 1100 ether);
    }

    function test_Mint_RevertsIfNotOwner() public {
        vm.prank(alice);
        vm.expectRevert();
        token.mint(alice, 100 ether);
    }

    function test_Mint_RevertsIfExceedsMaxSupply() public {
        uint256 available = token.MAX_SUPPLY() - token.totalSupply();

        vm.prank(owner);
        vm.expectRevert(
            abi.encodeWithSelector(
                GovernanceToken.ExceedsMaxSupply.selector,
                available + 1,
                available
            )
        );
        token.mint(alice, available + 1);
    }

    function test_MintBatch() public {
        address[] memory recipients = new address[](2);
        recipients[0] = alice;
        recipients[1] = bob;

        uint256[] memory amounts = new uint256[](2);
        amounts[0] = 100 ether;
        amounts[1] = 200 ether;

        vm.prank(owner);
        token.mintBatch(recipients, amounts);

        assertEq(token.balanceOf(alice), 1100 ether);
        assertEq(token.balanceOf(bob), 2200 ether);
    }

    function test_MintBatch_RevertsIfArrayMismatch() public {
        address[] memory recipients = new address[](2);
        recipients[0] = alice;
        recipients[1] = bob;

        uint256[] memory amounts = new uint256[](1);
        amounts[0] = 100 ether;

        vm.prank(owner);
        vm.expectRevert(GovernanceToken.ArrayLengthMismatch.selector);
        token.mintBatch(recipients, amounts);
    }

    function test_MintBatch_RevertsIfExceedsMaxSupply() public {
        address[] memory recipients = new address[](2);
        recipients[0] = alice;
        recipients[1] = bob;

        uint256 available = token.MAX_SUPPLY() - token.totalSupply();
        uint256[] memory amounts = new uint256[](2);
        amounts[0] = available;
        amounts[1] = 1;

        vm.prank(owner);
        vm.expectRevert(
            abi.encodeWithSelector(
                GovernanceToken.ExceedsMaxSupply.selector,
                available + 1,
                available
            )
        );
        token.mintBatch(recipients, amounts);
    }

    function test_Delegation() public {
        vm.prank(alice);
        token.delegate(alice);

        vm.roll(block.number + 1);

        assertEq(token.getVotes(alice), 1000 ether);
    }

    function test_Constructor_RevertsIfExceedsMaxSupply() public {
        address[] memory recipients = new address[](1);
        recipients[0] = alice;

        uint256[] memory amounts = new uint256[](1);
        amounts[0] = token.MAX_SUPPLY() + 1;

        vm.expectRevert(
            abi.encodeWithSelector(
                GovernanceToken.ExceedsMaxSupply.selector,
                token.MAX_SUPPLY() + 1,
                token.MAX_SUPPLY()
            )
        );
        new GovernanceToken("Test", "TEST", owner, recipients, amounts);
    }

    function test_Constructor_RevertsIfArrayMismatch() public {
        address[] memory recipients = new address[](2);
        recipients[0] = alice;
        recipients[1] = bob;

        uint256[] memory amounts = new uint256[](1);
        amounts[0] = 1000 ether;

        vm.expectRevert(GovernanceToken.ArrayLengthMismatch.selector);
        new GovernanceToken("Test", "TEST", owner, recipients, amounts);
    }
}
