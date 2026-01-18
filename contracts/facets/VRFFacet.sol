// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {Modifiers} from "./Modifiers.sol";
import {LibVRF} from "../libraries/LibVRF.sol";
import {VRFRequest} from "../storage/AppStorage.sol";

/**
 * @title VRFFacet
 * @notice VRF callback handler entry point
 * @dev Facet handles routing only; all logic lives in LibVRF
 * @author Eren
 */
contract VRFFacet is Modifiers {
    /// @notice VRF callback entry point - called by Binance Oracle VRF Coordinator
    /// @dev Binance Oracle may call either rawFulfillRandomWords or fulfillRandomWords
    /// @param requestId VRF request ID
    /// @param randomWords Array of random words
    function rawFulfillRandomWords(
        uint256 requestId,
        uint256[] calldata randomWords
    ) external onlyVRFCoordinator {
        LibVRF.fulfillRandomWords(requestId, randomWords);
    }

    /// @notice Alternative VRF callback entry point
    /// @param requestId VRF request ID
    /// @param randomWords Array of random words
    function fulfillRandomWords(
        uint256 requestId,
        uint256[] calldata randomWords
    ) external onlyVRFCoordinator {
        LibVRF.fulfillRandomWords(requestId, randomWords);
    }

    /// @notice Returns VRF request details
    function getVRFRequest(
        uint256 requestId
    ) external view returns (VRFRequest memory) {
        return LibVRF.getVRFRequest(requestId);
    }
}
