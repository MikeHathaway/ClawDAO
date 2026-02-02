// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {ERC20Permit} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import {ERC20Votes} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Votes.sol";
import {Nonces} from "@openzeppelin/contracts/utils/Nonces.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title GovernanceToken
/// @notice ERC20 governance token with voting capabilities and supply cap
/// @dev Used by DAOCore for governance voting power
contract GovernanceToken is ERC20, ERC20Permit, ERC20Votes, Ownable {
    /// @notice Maximum total supply (1 million tokens with 18 decimals)
    uint256 public constant MAX_SUPPLY = 1_000_000 * 10 ** 18;

    /// @notice Error thrown when minting would exceed max supply
    error ExceedsMaxSupply(uint256 requested, uint256 available);

    /// @notice Error thrown when array lengths don't match
    error ArrayLengthMismatch();

    /// @param name_ Token name
    /// @param symbol_ Token symbol
    /// @param owner_ Address that can mint tokens (typically DAOCore)
    /// @param initialRecipients Addresses to receive initial token allocation
    /// @param initialAmounts Amounts for each initial recipient
    constructor(
        string memory name_,
        string memory symbol_,
        address owner_,
        address[] memory initialRecipients,
        uint256[] memory initialAmounts
    ) ERC20(name_, symbol_) ERC20Permit(name_) Ownable(owner_) {
        if (initialRecipients.length != initialAmounts.length) {
            revert ArrayLengthMismatch();
        }

        uint256 totalInitial = 0;
        for (uint256 i = 0; i < initialAmounts.length; i++) {
            totalInitial += initialAmounts[i];
        }

        if (totalInitial > MAX_SUPPLY) {
            revert ExceedsMaxSupply(totalInitial, MAX_SUPPLY);
        }

        for (uint256 i = 0; i < initialRecipients.length; i++) {
            if (initialAmounts[i] > 0) {
                _mint(initialRecipients[i], initialAmounts[i]);
            }
        }
    }

    /// @notice Mint new tokens
    /// @dev Only callable by owner (DAOCore). Checks supply cap before minting.
    /// @param to Recipient address
    /// @param amount Amount to mint
    function mint(address to, uint256 amount) external onlyOwner {
        uint256 available = MAX_SUPPLY - totalSupply();
        if (amount > available) {
            revert ExceedsMaxSupply(amount, available);
        }
        _mint(to, amount);
    }

    /// @notice Batch mint tokens to multiple recipients
    /// @dev Only callable by owner. Checks total supply cap before any minting.
    /// @param recipients Array of recipient addresses
    /// @param amounts Array of amounts to mint
    function mintBatch(address[] calldata recipients, uint256[] calldata amounts) external onlyOwner {
        if (recipients.length != amounts.length) {
            revert ArrayLengthMismatch();
        }

        uint256 totalMint = 0;
        for (uint256 i = 0; i < amounts.length; i++) {
            totalMint += amounts[i];
        }

        uint256 available = MAX_SUPPLY - totalSupply();
        if (totalMint > available) {
            revert ExceedsMaxSupply(totalMint, available);
        }

        for (uint256 i = 0; i < recipients.length; i++) {
            if (amounts[i] > 0) {
                _mint(recipients[i], amounts[i]);
            }
        }
    }

    // Required overrides for ERC20Votes

    function _update(address from, address to, uint256 value) internal override(ERC20, ERC20Votes) {
        super._update(from, to, value);
    }

    function nonces(address owner_) public view override(ERC20Permit, Nonces) returns (uint256) {
        return super.nonces(owner_);
    }
}
