// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {AppStorage, LibAppStorage, DynastyResult, VRFRequest} from "../storage/AppStorage.sol";

/**
 * @title LibView
 * @notice Read-only query logic
 * @dev All query-related business logic lives here
 * @author Eren
 */
library LibView {
    // ============================================================
    //                        CONSTANTS
    // ============================================================

    uint256 internal constant ONE_DAY = 1 days;
    uint256 internal constant VRF_TIMEOUT = 30 minutes;

    // ============================================================
    //                      TREASURY QUERIES
    // ============================================================

    /// @notice Returns the current prize pool (excluding pending vesting)
    function getCurrentPot() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        uint256 balance = s.rebelToken.balanceOf(address(this));
        return balance - s.totalPendingVested;
    }

    /// @notice Returns the total token balance (including vesting)
    function getTotalBalance() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.rebelToken.balanceOf(address(this));
    }

    /// @notice Returns the total pending vesting amount
    function getTotalPendingVested() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.totalPendingVested;
    }

    // ============================================================
    //                       USER QUERIES
    // ============================================================

    /// @notice Returns a user's cumulative power in a dynasty
    function getUserCumulativePower(
        uint256 dynastyId,
        address user
    ) internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.dynastyUserCumulativePower[dynastyId][user];
    }

    // ============================================================
    //                      DYNASTY QUERIES
    // ============================================================

    /// @notice Returns the result of a completed dynasty
    function getDynastyResult(
        uint256 dynastyId
    ) internal view returns (DynastyResult memory) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.dynastyResults[dynastyId];
    }

    /// @notice Returns current dynasty information
    function getCurrentDynastyInfo()
        internal
        view
        returns (
            uint256 dynastyId,
            address holder,
            uint256 reignEnd,
            uint256 totalPower,
            uint256 potSize
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        uint256 balance = s.rebelToken.balanceOf(address(this));
        return (
            s.currentDynastyId,
            s.currentHolder,
            s.reignEndTime,
            s.totalRebelPowerThisDynasty,
            balance - s.totalPendingVested
        );
    }

    /// @notice Returns the current emperor
    function getCurrentHolder() internal view returns (address) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.currentHolder;
    }

    /// @notice Returns when the defense period ends
    function getReignEndTime() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.reignEndTime;
    }

    /// @notice Returns total power staked this dynasty
    function getTotalRebelPower() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.totalRebelPowerThisDynasty;
    }

    /// @notice Returns the current dynasty ID
    function getCurrentDynastyId() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.currentDynastyId;
    }

    /// @notice Returns whether the defense period has ended
    function isReignEnded() internal view returns (bool) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.currentHolder != address(0) && block.timestamp >= s.reignEndTime;
    }

    /// @notice Returns remaining time in the defense period
    function getRemainingReignTime() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        if (s.currentHolder == address(0)) return 0;
        if (block.timestamp >= s.reignEndTime) return 0;
        return s.reignEndTime - block.timestamp;
    }

    /// @notice Returns the number of challenges this dynasty
    function getChallengeCountThisDynasty() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.challengeCountThisDynasty;
    }

    /// @notice Returns the number of unique challengers this dynasty
    function getUniqueChallengersThisDynasty() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.uniqueChallengersThisDynasty;
    }

    /// @notice Returns whether a user has challenged this dynasty
    function hasUserChallengedThisDynasty(address user) internal view returns (bool) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.dynastyHasChallenged[s.currentDynastyId][user];
    }

    /// @notice Returns the number of pending VRF requests
    function getPendingVRFRequests() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.pendingVRFRequests;
    }

    /// @notice Returns a user's pending VRF request ID
    /// @param user User address
    /// @return requestId Request ID, or 0 if no pending request
    function getUserPendingRequestId(address user) internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.userPendingRequestId[user];
    }

    // ============================================================
    //                      CONFIG QUERIES
    // ============================================================

    /// @notice Returns the token address
    function getRebelToken() internal view returns (address) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return address(s.rebelToken);
    }

    /// @notice Returns the minimum pot threshold
    function getMinPotThreshold() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.minPotThreshold;
    }

    /// @notice Returns the minimum power amount
    function getMinPowerAmount() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.minPowerAmount;
    }

    /// @notice Returns the minimum power percentage
    function getMinPowerPercentage() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.minPowerPercentage;
    }

    /// @notice Returns the defense duration in seconds
    function getReignDuration() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.reignDuration;
    }

    /// @notice Returns the developer address
    function getDevAddress() internal view returns (address) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.devAddress;
    }

    /// @notice Returns the developer fee percentage
    function getDevFeePercentage() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.devFeePercentage;
    }

    /// @notice Returns the contract version
    function getVersion() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.version;
    }

    /// @notice Returns the failed challenge distribution shares
    /// @return emperorShare Share to emperor (basis points)
    /// @return burnShare Share to burn (basis points)
    /// @return treasuryShare Share to treasury (basis points)
    function getFailedChallengeShares()
        internal
        view
        returns (
            uint256 emperorShare,
            uint256 burnShare,
            uint256 treasuryShare
        )
    {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return (
            s.failedChallengeEmperorShare,
            s.failedChallengeBurnShare,
            s.failedChallengeTreasuryShare
        );
    }

    // ============================================================
    //                      VRF CONFIG QUERIES
    // ============================================================

    /// @notice Returns the VRF coordinator address
    function getVRFCoordinator() internal view returns (address) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.vrfCoordinator;
    }

    /// @notice Returns the VRF subscription ID
    function getSubscriptionId() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.subscriptionId;
    }

    /// @notice Returns the VRF key hash
    function getKeyHash() internal view returns (bytes32) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.keyHash;
    }

    // ============================================================
    //                    VESTING CONFIG QUERIES
    // ============================================================

    /// @notice Returns the vesting interval in seconds
    /// @dev Returns stored value if set, otherwise defaults to 1 day (86400)
    function getVestingInterval() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.vestingInterval > 0 ? s.vestingInterval : 1 days;
    }
}
