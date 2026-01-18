// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {Modifiers} from "./Modifiers.sol";
import {LibGame} from "../libraries/LibGame.sol";

/**
 * @title GameFacet
 * @notice Core game entry point - challenge, claim throne, cancel challenge
 * @dev Facet handles routing only; all logic lives in LibGame
 * @author Eren
 */
contract GameFacet is Modifiers {
    /// @notice Challenge the current emperor
    /// @param powerAmount Amount of power to stake
    /// @dev Requires 0.0001 BNB to cover Binance Oracle VRF fee
    function riseUp(uint256 powerAmount) external payable nonReentrant whenNotPaused {
        LibGame.riseUp(powerAmount);
    }

    /// @notice Claim the throne after defending for the required duration
    function claimThrone() external nonReentrant whenNotPaused {
        LibGame.claimThrone();
    }

    /// @notice Cancel a challenge after VRF timeout and receive refund
    /// @param requestId VRF request ID to cancel
    /// @dev Requires waiting 10 blocks before cancellation is allowed
    function cancelChallenge(uint256 requestId) external nonReentrant {
        LibGame.cancelChallenge(requestId);
    }
}
