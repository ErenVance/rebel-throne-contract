// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {Modifiers} from "./Modifiers.sol";
import {LibVesting} from "../libraries/LibVesting.sol";

/**
 * @title VestingFacet
 * @notice Dynasty-level vesting reward claim entry point
 * @dev Facet handles routing only; all logic lives in LibVesting
 * @author Eren
 */
contract VestingFacet is Modifiers {
    // ============================================================
    //                        CLAIM FUNCTIONS
    // ============================================================

    /// @notice Claims vesting rewards from multiple dynasties (1 portion per dynasty per call)
    /// @param dynastyIds Array of dynasty IDs to claim from
    /// @dev Each dynasty in the array will claim exactly 1 portion if available
    function claimFromDynasties(uint256[] calldata dynastyIds) external nonReentrant whenNotPaused {
        LibVesting.claimFromDynasties(dynastyIds);
    }

    // ============================================================
    //                        VIEW FUNCTIONS
    // ============================================================

    /// @notice Returns the user's winning dynasty IDs
    /// @param user User address
    /// @return Array of dynasty IDs where user won
    function getUserWinningDynasties(
        address user
    ) external view returns (uint256[] memory) {
        return LibVesting.getUserWinningDynasties(user);
    }

    /// @notice Returns vesting info for a dynasty
    /// @param dynastyId Dynasty ID
    /// @return winner Winner address
    /// @return createdAt Creation timestamp
    /// @return claimedPortions Number of claimed portions
    /// @return totalAmount Total vesting amount
    /// @return dailyAmount Daily amount (first 4 days)
    /// @return lastDayAmount Last day amount
    /// @return claimedAmount Total claimed amount
    /// @return lastClaimTime Last claim timestamp
    function getDynastyVestingInfo(
        uint256 dynastyId
    ) external view returns (
        address winner,
        uint64 createdAt,
        uint32 claimedPortions,
        uint256 totalAmount,
        uint256 dailyAmount,
        uint256 lastDayAmount,
        uint256 claimedAmount,
        uint64 lastClaimTime
    ) {
        return LibVesting.getDynastyVestingInfo(dynastyId);
    }

    /// @notice Returns the next claimable time for a dynasty
    /// @param dynastyId Dynasty ID
    /// @return nextClaimTime Timestamp when next portion can be claimed (0 if fully claimed)
    function getNextClaimTime(uint256 dynastyId) external view returns (uint256 nextClaimTime) {
        return LibVesting.getNextClaimTime(dynastyId);
    }

    /// @notice Checks if a dynasty can be claimed now
    /// @param dynastyId Dynasty ID
    /// @return canClaim True if at least 1 portion can be claimed
    function canClaimNow(uint256 dynastyId) external view returns (bool canClaim) {
        return LibVesting.canClaimNow(dynastyId);
    }

    /// @notice Returns the claimable amount for a dynasty
    /// @param dynastyId Dynasty ID
    /// @return claimableAmount Amount that can be claimed now
    /// @return claimablePortions Number of portions that can be claimed
    function getDynastyClaimableAmount(
        uint256 dynastyId
    ) external view returns (uint256 claimableAmount, uint256 claimablePortions) {
        return LibVesting.getDynastyClaimableAmount(dynastyId);
    }

    /// @notice Returns total claimable amount across all user's dynasties
    /// @param user User address
    /// @return totalClaimable Total amount claimable now
    /// @return dynastyIds Dynasty IDs with claimable amounts
    /// @return amounts Claimable amount for each dynasty
    function getUserTotalClaimable(
        address user
    ) external view returns (uint256 totalClaimable, uint256[] memory dynastyIds, uint256[] memory amounts) {
        return LibVesting.getUserTotalClaimable(user);
    }

    /// @notice Returns the remaining amount for a dynasty
    /// @param dynastyId Dynasty ID
    /// @return Remaining unclaimed amount
    function getDynastyRemainingAmount(
        uint256 dynastyId
    ) external view returns (uint256) {
        return LibVesting.getDynastyRemainingAmount(dynastyId);
    }

    /// @notice Returns the vesting interval in seconds
    /// @return Vesting interval (default 1 day)
    function getVestingInterval() external view returns (uint256) {
        return LibVesting.getVestingInterval();
    }
}
