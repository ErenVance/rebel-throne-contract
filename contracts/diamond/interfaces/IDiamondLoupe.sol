// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

/**
 * @title IDiamondLoupe
 * @notice Diamond introspection interface per EIP-2535
 * @dev Provides functions to query facet information
 */
interface IDiamondLoupe {
    struct Facet {
        address facetAddress;
        bytes4[] functionSelectors;
    }

    /// @notice Returns all facets and their function selectors
    function facets() external view returns (Facet[] memory facets_);

    /// @notice Returns all function selectors for a given facet
    function facetFunctionSelectors(
        address _facet
    ) external view returns (bytes4[] memory facetFunctionSelectors_);

    /// @notice Returns all facet addresses
    function facetAddresses()
        external
        view
        returns (address[] memory facetAddresses_);

    /// @notice Returns the facet that implements a given selector
    function facetAddress(
        bytes4 _functionSelector
    ) external view returns (address facetAddress_);
}
