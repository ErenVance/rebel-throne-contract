// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {IDiamondCut} from "../diamond/interfaces/IDiamondCut.sol";
import {LibDiamond} from "../diamond/libraries/LibDiamond.sol";

/**
 * @title DiamondCutFacet
 * @notice Manages facet registration and upgrades
 * @dev Only callable by the contract owner
 */
contract DiamondCutFacet is IDiamondCut {
    /// @notice Adds, replaces, or removes functions and optionally runs initialization
    /// @param _diamondCut Array of facet cut structs
    /// @param _init Address of initialization contract
    /// @param _calldata Calldata for initialization
    function diamondCut(
        FacetCut[] calldata _diamondCut,
        address _init,
        bytes calldata _calldata
    ) external override {
        LibDiamond.enforceIsContractOwner();
        LibDiamond.diamondCut(_diamondCut, _init, _calldata);
    }
}
