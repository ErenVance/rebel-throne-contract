// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {LibView} from "../libraries/LibView.sol";
import {DynastyResult} from "../storage/AppStorage.sol";

/**
 * @title ViewFacet
 * @notice Read-only game state queries
 * @dev Facet handles routing only; all logic lives in LibView
 * @author Eren
 */
contract ViewFacet {
    // ============================================================
    //                      TREASURY QUERIES
    // ============================================================

    /// @notice Returns the current prize pool (excluding pending vesting)
    function getCurrentPot() external view returns (uint256) {
        return LibView.getCurrentPot();
    }

    /// @notice Returns the total token balance (including vesting)
    function getTotalBalance() external view returns (uint256) {
        return LibView.getTotalBalance();
    }

    /// @notice Returns the total pending vesting amount
    function getTotalPendingVested() external view returns (uint256) {
        return LibView.getTotalPendingVested();
    }

    // ============================================================
    //                       USER QUERIES
    // ============================================================

    /// @notice Returns a user's cumulative power in a dynasty
    function getUserCumulativePower(
        uint256 dynastyId,
        address user
    ) external view returns (uint256) {
        return LibView.getUserCumulativePower(dynastyId, user);
    }

    // ============================================================
    //                      DYNASTY QUERIES
    // ============================================================

    /// @notice Returns the result of a completed dynasty
    function getDynastyResult(
        uint256 dynastyId
    ) external view returns (DynastyResult memory) {
        return LibView.getDynastyResult(dynastyId);
    }

    /// @notice Returns current dynasty information
    function getCurrentDynastyInfo()
        external
        view
        returns (
            uint256 dynastyId,
            address holder,
            uint256 reignEnd,
            uint256 totalPower,
            uint256 potSize
        )
    {
        return LibView.getCurrentDynastyInfo();
    }

    /// @notice Returns the current emperor
    function getCurrentHolder() external view returns (address) {
        return LibView.getCurrentHolder();
    }

    /// @notice Returns when the defense period ends
    function getReignEndTime() external view returns (uint256) {
        return LibView.getReignEndTime();
    }

    /// @notice Returns total power staked this dynasty
    function getTotalRebelPower() external view returns (uint256) {
        return LibView.getTotalRebelPower();
    }

    /// @notice Returns the current dynasty ID
    function getCurrentDynastyId() external view returns (uint256) {
        return LibView.getCurrentDynastyId();
    }

    /// @notice Returns whether the defense period has ended
    function isReignEnded() external view returns (bool) {
        return LibView.isReignEnded();
    }

    /// @notice Returns remaining time in the defense period
    function getRemainingReignTime() external view returns (uint256) {
        return LibView.getRemainingReignTime();
    }

    /// @notice Returns the number of challenges this dynasty
    function getChallengeCountThisDynasty() external view returns (uint256) {
        return LibView.getChallengeCountThisDynasty();
    }

    /// @notice Returns the number of unique challengers this dynasty
    function getUniqueChallengersThisDynasty() external view returns (uint256) {
        return LibView.getUniqueChallengersThisDynasty();
    }

    /// @notice Returns whether a user has challenged this dynasty
    function hasUserChallengedThisDynasty(address user) external view returns (bool) {
        return LibView.hasUserChallengedThisDynasty(user);
    }

    /// @notice Returns the number of pending VRF requests
    function getPendingVRFRequests() external view returns (uint256) {
        return LibView.getPendingVRFRequests();
    }

    /// @notice Returns a user's pending VRF request ID
    /// @param user User address
    /// @return requestId Request ID, or 0 if no pending request
    function getUserPendingRequestId(address user) external view returns (uint256) {
        return LibView.getUserPendingRequestId(user);
    }

    // ============================================================
    //                      CONFIG QUERIES
    // ============================================================

    /// @notice Returns the token address
    function getRebelToken() external view returns (address) {
        return LibView.getRebelToken();
    }

    /// @notice Returns the minimum pot threshold
    function getMinPotThreshold() external view returns (uint256) {
        return LibView.getMinPotThreshold();
    }

    /// @notice Returns the minimum power amount
    function getMinPowerAmount() external view returns (uint256) {
        return LibView.getMinPowerAmount();
    }

    /// @notice Returns the minimum power percentage
    function getMinPowerPercentage() external view returns (uint256) {
        return LibView.getMinPowerPercentage();
    }

    /// @notice Returns the defense duration in seconds
    function getReignDuration() external view returns (uint256) {
        return LibView.getReignDuration();
    }

    /// @notice Returns the developer address
    function getDevAddress() external view returns (address) {
        return LibView.getDevAddress();
    }

    /// @notice Returns the developer fee percentage
    function getDevFeePercentage() external view returns (uint256) {
        return LibView.getDevFeePercentage();
    }

    /// @notice Returns the contract version
    function getVersion() external view returns (uint256) {
        return LibView.getVersion();
    }

    /// @notice Returns the failed challenge distribution shares
    /// @return emperorShare Share to emperor (basis points)
    /// @return burnShare Share to burn (basis points)
    /// @return treasuryShare Share to treasury (basis points)
    function getFailedChallengeShares()
        external
        view
        returns (
            uint256 emperorShare,
            uint256 burnShare,
            uint256 treasuryShare
        )
    {
        return LibView.getFailedChallengeShares();
    }

    // ============================================================
    //                      VRF CONFIG QUERIES
    // ============================================================

    /// @notice Returns the VRF coordinator address
    function getVRFCoordinator() external view returns (address) {
        return LibView.getVRFCoordinator();
    }

    /// @notice Returns the VRF subscription ID
    function getSubscriptionId() external view returns (uint256) {
        return LibView.getSubscriptionId();
    }

    /// @notice Returns the VRF key hash
    function getKeyHash() external view returns (bytes32) {
        return LibView.getKeyHash();
    }

    // ============================================================
    //                    VESTING CONFIG QUERIES
    // ============================================================

    /// @notice Returns the vesting interval in seconds
    /// @dev Returns stored value if set, otherwise defaults to 1 day (86400)
    function getVestingInterval() external view returns (uint256) {
        return LibView.getVestingInterval();
    }
}
