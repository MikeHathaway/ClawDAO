// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IVotes} from "@openzeppelin/contracts/governance/utils/IVotes.sol";

/// @title IGovernanceToken
/// @notice Interface for the DAO governance token
interface IGovernanceToken is IERC20, IVotes {
    /// @notice Mint new tokens (only callable by owner/DAOCore)
    /// @param to The recipient address
    /// @param amount The amount to mint
    function mint(address to, uint256 amount) external;

    /// @notice Get the maximum supply cap
    /// @return The maximum total supply allowed
    function MAX_SUPPLY() external view returns (uint256);
}
