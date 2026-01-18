// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

/**
 * @title LibErrors
 * @notice RebelThrone custom error definitions
 * @dev Centralized error management for all contracts
 */
library LibErrors {
    // =========================================================================
    //                          MODIFIER ERRORS
    // =========================================================================

    /// @notice Contract is not paused
    error NOT_PAUSED();

    /// @notice Contract is paused
    error PAUSED();

    /// @notice Reentrant call detected
    error REENTRANT_CALL();

    /// @notice Caller lacks required role
    error MISSING_ROLE(bytes32 role);

    // =========================================================================
    //                          ADMIN ERRORS
    // =========================================================================

    /// @notice Invalid address provided
    error INVALID_ADDRESS();

    /// @notice Invalid configuration value
    error INVALID_CONFIG();

    /// @notice Fee percentage exceeds maximum
    error FEE_TOO_HIGH();

    /// @notice Failed challenge share config invalid (must sum to 10000)
    error INVALID_SHARE_CONFIG();

    // =========================================================================
    //                          GAME ERRORS
    // =========================================================================

    /// @notice Cannot challenge yourself
    error CANNOT_CHALLENGE_SELF();

    /// @notice Power amount too small
    error POWER_TOO_SMALL();

    /// @notice Prize pool below minimum threshold
    error POT_TOO_SMALL();

    /// @notice Power below minimum percentage requirement
    error POWER_BELOW_MIN_PERCENTAGE();

    /// @notice No current throne holder exists
    error NO_CURRENT_HOLDER();

    /// @notice Defense period has not ended
    error REIGN_NOT_ENDED();

    /// @notice Prize pool is empty
    error POT_EMPTY();

    // =========================================================================
    //                          VRF ERRORS
    // =========================================================================

    /// @notice VRF request does not exist
    error INVALID_VRF_REQUEST();

    /// @notice VRF request already fulfilled
    error VRF_ALREADY_FULFILLED();

    /// @notice VRF request has not timed out
    error VRF_NOT_TIMED_OUT();

    /// @notice Caller is not the VRF coordinator
    error NOT_VRF_COORDINATOR();

    /// @notice User already has a pending VRF request
    error HAS_PENDING_REQUEST();

    /// @notice Caller is not the original challenger
    error NOT_CHALLENGER();

    /// @notice Challenge already cancelled
    error ALREADY_CANCELLED();

    /// @notice Cancel attempted too early (must wait 10 blocks)
    error CANCEL_TOO_EARLY();

    /// @notice Insufficient BNB sent for VRF fee
    error INSUFFICIENT_VRF_FEE();

    // =========================================================================
    //                          VESTING ERRORS
    // =========================================================================

    /// @notice No dynasty IDs provided
    error NO_DYNASTY_IDS();

    /// @notice Invalid dynasty ID (no vesting record exists)
    error INVALID_DYNASTY_ID();

    /// @notice Caller is not the vesting winner
    error NOT_VESTING_WINNER();

    /// @notice No claimable amount available
    error NO_CLAIMABLE_AMOUNT();
}
