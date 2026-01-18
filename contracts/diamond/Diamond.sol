// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {LibDiamond} from "./libraries/LibDiamond.sol";
import {IDiamondCut} from "./interfaces/IDiamondCut.sol";

/**
 * @title Diamond
 * @notice Diamond proxy contract implementing EIP-2535
 * @dev Routes all calls to the appropriate facet via fallback
 * @author RebelThrone Team
 */
contract Diamond {
    /// @notice Initializes the diamond with owner and bootstrap facet
    /// @param _contractOwner Address of the contract owner
    /// @param _diamondCutFacet Address of the DiamondCutFacet for bootstrap
    constructor(address _contractOwner, address _diamondCutFacet) payable {
        LibDiamond.setContractOwner(_contractOwner);

        // Bootstrap with diamondCut function
        IDiamondCut.FacetCut[] memory cut = new IDiamondCut.FacetCut[](1);
        bytes4[] memory functionSelectors = new bytes4[](1);
        functionSelectors[0] = IDiamondCut.diamondCut.selector;
        cut[0] = IDiamondCut.FacetCut({
            facetAddress: _diamondCutFacet,
            action: IDiamondCut.FacetCutAction.Add,
            functionSelectors: functionSelectors
        });
        LibDiamond.diamondCut(cut, address(0), "");
    }

    /// @notice Routes calls to the appropriate facet
    /// @dev Looks up the facet for the selector and delegates execution
    fallback() external payable {
        LibDiamond.DiamondStorage storage ds;
        bytes32 position = LibDiamond.DIAMOND_STORAGE_POSITION;
        // Load diamond storage
        assembly {
            ds.slot := position
        }
        // Get facet address for selector
        address facet = ds.selectorToFacetAndPosition[msg.sig].facetAddress;
        require(facet != address(0), "Diamond: Function does not exist");
        // Delegate call to facet
        assembly {
            // Copy calldata to memory
            calldatacopy(0, 0, calldatasize())
            // Execute delegatecall
            let result := delegatecall(gas(), facet, 0, calldatasize(), 0, 0)
            // Copy return data
            returndatacopy(0, 0, returndatasize())
            // Return or revert based on result
            switch result
            case 0 {
                revert(0, returndatasize())
            }
            default {
                return(0, returndatasize())
            }
        }
    }

    /// @notice Accepts ETH transfers
    receive() external payable {}
}
