// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

/**
 * @title IDiamondCut
 * @notice Diamond cut interface per EIP-2535
 * @dev Used to add, replace, or remove facet functions
 */
interface IDiamondCut {
    enum FacetCutAction {
        Add,     // Add new functions
        Replace, // Replace existing functions
        Remove   // Remove functions
    }

    struct FacetCut {
        address facetAddress;      // Facet contract address
        FacetCutAction action;     // Action to perform
        bytes4[] functionSelectors; // Function selectors to modify
    }

    /// @notice Emitted when a diamond cut is executed
    event DiamondCut(FacetCut[] _diamondCut, address _init, bytes _calldata);

    /// @notice Adds, replaces, or removes functions and optionally runs initialization
    /// @param _diamondCut Facet addresses and function selectors
    /// @param _init Address of initialization contract (or address(0) to skip)
    /// @param _calldata Calldata for initialization function
    function diamondCut(
        FacetCut[] calldata _diamondCut,
        address _init,
        bytes calldata _calldata
    ) external;
}
