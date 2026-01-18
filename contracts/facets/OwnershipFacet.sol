// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {LibDiamond} from "../diamond/libraries/LibDiamond.sol";
import {IERC173} from "../diamond/interfaces/IERC173.sol";

/**
 * @title OwnershipFacet
 * @notice Ownership management per ERC-173
 * @dev Manages diamond contract ownership
 */
contract OwnershipFacet is IERC173 {
    /// @notice Transfers ownership to a new address
    /// @param _newOwner Address of the new owner
    function transferOwnership(address _newOwner) external override {
        LibDiamond.enforceIsContractOwner();
        LibDiamond.setContractOwner(_newOwner);
    }

    /// @notice Returns the current owner
    function owner() external view override returns (address owner_) {
        owner_ = LibDiamond.contractOwner();
    }
}
