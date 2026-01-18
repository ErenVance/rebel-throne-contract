// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

/**
 * @title IERC173
 * @notice Contract ownership standard per ERC-173
 */
interface IERC173 {
    /// @notice Emitted when ownership is transferred
    event OwnershipTransferred(
        address indexed previousOwner,
        address indexed newOwner
    );

    /// @notice Returns the current owner address
    function owner() external view returns (address owner_);

    /// @notice Transfers ownership to a new address
    function transferOwnership(address _newOwner) external;
}
