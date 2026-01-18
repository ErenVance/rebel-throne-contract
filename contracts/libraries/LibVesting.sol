// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {AppStorage, LibAppStorage, VestingRecord} from "../storage/AppStorage.sol";
import {LibErrors} from "./LibErrors.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title LibVesting
 * @notice Dynasty-level vesting reward logic
 * @dev Each dynasty has its own independent vesting record
 * @dev Each dynasty can only claim 1 portion per call, with vestingInterval between claims
 * @author Eren
 */
library LibVesting {
    using SafeERC20 for IERC20;

    // ============================================================
    //                        CONSTANTS
    // ============================================================

    uint256 internal constant DEFAULT_VESTING_INTERVAL = 1 days;
    uint32 internal constant TOTAL_PORTIONS = 5;

    // ============================================================
    //                        INTERNAL HELPERS
    // ============================================================

    /// @notice Returns the effective vesting interval
    /// @dev Returns stored value if set, otherwise defaults to 1 day
    function _getVestingInterval() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.vestingInterval > 0 ? s.vestingInterval : DEFAULT_VESTING_INTERVAL;
    }

    /// @notice Calculates the next claimable time for a dynasty
    /// @param record The vesting record
    /// @return nextTime The timestamp when next portion can be claimed
    function _calculateNextClaimTime(VestingRecord storage record) internal view returns (uint256 nextTime) {
        uint256 vestingInterval = _getVestingInterval();

        if (record.claimedPortions == 0) {
            // First portion: available after createdAt + vestingInterval
            nextTime = record.createdAt + vestingInterval;
        } else {
            // Subsequent portions: available after lastClaimTime + vestingInterval
            nextTime = record.lastClaimTime + vestingInterval;
        }
    }

    /// @notice Checks if a single portion can be claimed now
    /// @param record The vesting record
    /// @return True if 1 portion can be claimed
    function _canClaimSinglePortion(VestingRecord storage record) internal view returns (bool) {
        if (record.winner == address(0)) return false;
        if (record.claimedPortions >= TOTAL_PORTIONS) return false;

        uint256 nextClaimTime = _calculateNextClaimTime(record);
        return block.timestamp >= nextClaimTime;
    }

    // ============================================================
    //                        SETUP LOGIC
    // ============================================================

    /// @notice Creates a vesting record for a dynasty
    /// @param s AppStorage reference
    /// @param winner Winner address
    /// @param totalAmount Total vesting amount
    /// @param dynastyId Dynasty ID
    function setupDynastyVesting(
        AppStorage storage s,
        address winner,
        uint256 totalAmount,
        uint256 dynastyId
    ) internal {
        // Calculate daily amounts
        uint256 daily = totalAmount / TOTAL_PORTIONS;
        uint256 lastDay = totalAmount - (daily * (TOTAL_PORTIONS - 1));

        // Create vesting record
        s.dynastyVestingRecords[dynastyId] = VestingRecord({
            winner: winner,
            createdAt: uint64(block.timestamp),
            claimedPortions: 0,
            lastClaimTime: 0, // Not claimed yet
            totalAmount: totalAmount,
            dailyAmount: daily,
            lastDayAmount: lastDay,
            claimedAmount: 0
        });

        // Track user's winning dynasties
        s.userWinningDynasties[winner].push(dynastyId);

        emit IDiamondEvents.VestingRoundCreated(
            dynastyId,
            winner,
            totalAmount,
            daily,
            lastDay
        );
    }

    // ============================================================
    //                        CLAIM LOGIC
    // ============================================================

    /// @notice Claims vesting rewards from multiple dynasties (1 portion per dynasty)
    /// @param dynastyIds Array of dynasty IDs to claim from
    /// @dev Each dynasty in the array will claim exactly 1 portion if available
    function claimFromDynasties(uint256[] calldata dynastyIds) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();

        if (dynastyIds.length == 0) revert LibErrors.NO_DYNASTY_IDS();

        uint256 totalClaimAmount = 0;
        uint256[] memory claimedAmounts = new uint256[](dynastyIds.length);
        uint32[] memory portionIndexes = new uint32[](dynastyIds.length);

        // Process each dynasty - claim exactly 1 portion per dynasty
        for (uint256 i = 0; i < dynastyIds.length; i++) {
            uint256 dynastyId = dynastyIds[i];
            VestingRecord storage record = s.dynastyVestingRecords[dynastyId];

            // Validate ownership
            if (record.winner == address(0)) revert LibErrors.INVALID_DYNASTY_ID();
            if (record.winner != msg.sender) revert LibErrors.NOT_VESTING_WINNER();

            // Check if fully claimed
            if (record.claimedPortions >= TOTAL_PORTIONS) {
                claimedAmounts[i] = 0;
                portionIndexes[i] = 0;
                continue;
            }

            // Check if can claim now (time check)
            if (!_canClaimSinglePortion(record)) {
                claimedAmounts[i] = 0;
                portionIndexes[i] = 0;
                continue;
            }

            // Calculate amount for this single portion
            uint32 portionIndex = record.claimedPortions; // 0-indexed
            uint256 claimAmount;
            if (portionIndex == TOTAL_PORTIONS - 1) {
                // Last portion (index 4)
                claimAmount = record.lastDayAmount;
            } else {
                claimAmount = record.dailyAmount;
            }

            // Update record - claim exactly 1 portion
            record.claimedPortions += 1;
            record.claimedAmount += claimAmount;
            record.lastClaimTime = uint64(block.timestamp);

            // Update total pending vested
            s.totalPendingVested -= claimAmount;

            claimedAmounts[i] = claimAmount;
            portionIndexes[i] = portionIndex + 1; // 1-indexed for event
            totalClaimAmount += claimAmount;
        }

        if (totalClaimAmount == 0) revert LibErrors.NO_CLAIMABLE_AMOUNT();

        // Calculate and deduct dev fee
        uint256 devFee = (totalClaimAmount * s.devFeePercentage) / 10000;
        uint256 userReceive = totalClaimAmount - devFee;

        // Transfer tokens
        s.rebelToken.safeTransfer(msg.sender, userReceive);
        if (devFee > 0) {
            s.rebelToken.safeTransfer(s.devAddress, devFee);
            // Use first dynasty ID for dev fee event
            emit IDiamondEvents.DevFeePaid(dynastyIds[0], s.devAddress, devFee, 1);
        }

        emit IDiamondEvents.VestingClaimed(
            msg.sender,
            dynastyIds,
            claimedAmounts,
            userReceive,
            devFee
        );
    }

    // ============================================================
    //                         QUERIES
    // ============================================================

    /// @notice Returns the user's winning dynasty IDs
    function getUserWinningDynasties(
        address user
    ) internal view returns (uint256[] memory) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.userWinningDynasties[user];
    }

    /// @notice Returns vesting info for a dynasty
    function getDynastyVestingInfo(
        uint256 dynastyId
    ) internal view returns (
        address winner,
        uint64 createdAt,
        uint32 claimedPortions,
        uint256 totalAmount,
        uint256 dailyAmount,
        uint256 lastDayAmount,
        uint256 claimedAmount,
        uint64 lastClaimTime
    ) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        VestingRecord storage record = s.dynastyVestingRecords[dynastyId];

        return (
            record.winner,
            record.createdAt,
            record.claimedPortions,
            record.totalAmount,
            record.dailyAmount,
            record.lastDayAmount,
            record.claimedAmount,
            record.lastClaimTime
        );
    }

    /// @notice Returns the next claimable time for a dynasty
    /// @param dynastyId Dynasty ID
    /// @return nextClaimTime Timestamp when next portion can be claimed (0 if fully claimed)
    function getNextClaimTime(uint256 dynastyId) internal view returns (uint256 nextClaimTime) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        VestingRecord storage record = s.dynastyVestingRecords[dynastyId];

        if (record.winner == address(0)) return 0;
        if (record.claimedPortions >= TOTAL_PORTIONS) return 0;

        return _calculateNextClaimTime(record);
    }

    /// @notice Checks if a dynasty can be claimed now
    /// @param dynastyId Dynasty ID
    /// @return canClaim True if at least 1 portion can be claimed
    function canClaimNow(uint256 dynastyId) internal view returns (bool canClaim) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        VestingRecord storage record = s.dynastyVestingRecords[dynastyId];

        return _canClaimSinglePortion(record);
    }

    /// @notice Returns the claimable amount for a dynasty (1 portion max now)
    /// @dev With the new logic, only 1 portion can be claimed at a time
    function getDynastyClaimableAmount(
        uint256 dynastyId
    ) internal view returns (uint256 claimableAmount, uint256 claimablePortions) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        VestingRecord storage record = s.dynastyVestingRecords[dynastyId];

        if (!_canClaimSinglePortion(record)) return (0, 0);

        // Only 1 portion can be claimed at a time
        claimablePortions = 1;

        // Calculate amount for this single portion
        uint32 portionIndex = record.claimedPortions; // 0-indexed
        if (portionIndex == TOTAL_PORTIONS - 1) {
            // Last portion (index 4)
            claimableAmount = record.lastDayAmount;
        } else {
            claimableAmount = record.dailyAmount;
        }
    }

    /// @notice Returns total claimable amount across all user's dynasties
    /// @dev Each dynasty can only claim 1 portion at a time
    function getUserTotalClaimable(
        address user
    ) internal view returns (uint256 totalClaimable, uint256[] memory dynastyIds, uint256[] memory amounts) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        uint256[] storage winningDynasties = s.userWinningDynasties[user];

        // First pass: count dynasties with claimable amounts
        uint256 count = 0;
        for (uint256 i = 0; i < winningDynasties.length; i++) {
            (uint256 claimable, ) = getDynastyClaimableAmount(winningDynasties[i]);
            if (claimable > 0) count++;
        }

        // Allocate arrays
        dynastyIds = new uint256[](count);
        amounts = new uint256[](count);

        // Second pass: fill arrays
        uint256 index = 0;
        for (uint256 i = 0; i < winningDynasties.length; i++) {
            (uint256 claimable, ) = getDynastyClaimableAmount(winningDynasties[i]);
            if (claimable > 0) {
                dynastyIds[index] = winningDynasties[i];
                amounts[index] = claimable;
                totalClaimable += claimable;
                index++;
            }
        }
    }

    /// @notice Returns the remaining amount for a dynasty
    function getDynastyRemainingAmount(
        uint256 dynastyId
    ) internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        VestingRecord storage record = s.dynastyVestingRecords[dynastyId];

        if (record.winner == address(0)) return 0;
        return record.totalAmount - record.claimedAmount;
    }

    /// @notice Returns the vesting interval in seconds
    function getVestingInterval() internal view returns (uint256) {
        return _getVestingInterval();
    }
}
