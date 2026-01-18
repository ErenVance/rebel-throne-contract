// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {AppStorage, LibAppStorage, VRFRequest} from "../storage/AppStorage.sol";
import {LibErrors} from "./LibErrors.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title LibVRF
 * @notice VRF callback processing logic
 * @dev Power is added to totalPower only after VRF callback (when duel occurs)
 * @author Eren
 */
library LibVRF {
    using SafeERC20 for IERC20;

    // ============================================================
    //                        CONSTANTS
    // ============================================================

    uint256 internal constant PRECISION = 1e18;

    // ============================================================
    //                      VRF CALLBACK
    // ============================================================

    /// @notice VRF callback - receives randomness and determines challenge outcome
    /// @param requestId VRF request ID
    /// @param randomWords Array of random words
    /// @dev If dynasty has ended, automatically refunds the challenger
    function fulfillRandomWords(
        uint256 requestId,
        uint256[] calldata randomWords
    ) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        VRFRequest storage request = s.vrfRequests[requestId];

        // Validate request
        if (request.challenger == address(0)) revert LibErrors.INVALID_VRF_REQUEST();
        if (request.fulfilled) revert LibErrors.VRF_ALREADY_FULFILLED();
        if (request.cancelled) revert LibErrors.ALREADY_CANCELLED();

        // Mark as fulfilled
        request.fulfilled = true;

        // Update pending state
        s.pendingVRFRequests--;
        s.userPendingRequestId[request.challenger] = 0;

        uint256 power = request.powerAmount;
        address challenger = request.challenger;

        // Check if dynasty has ended (emperor already claimed)
        if (request.dynastyId != s.currentDynastyId) {
            // Dynasty ended, refund challenger
            s.rebelToken.safeTransfer(challenger, power);
            emit IDiamondEvents.VRFExpired(requestId, request.dynastyId, challenger, power);
            emit IDiamondEvents.TokensWithdrawn(challenger, power, request.dynastyId);
            return;
        }

        // Dynasty still active, execute duel logic
        // Use actual totalPower at callback time (not the value recorded at request time)
        uint256 actualTotalPower = s.totalRebelPowerThisDynasty;
        uint256 totalPowerAfter = actualTotalPower + power;
        s.totalRebelPowerThisDynasty = totalPowerAfter;
        s.dynastyUserCumulativePower[s.currentDynastyId][challenger] += power;

        // Update challenge stats (only after VRF callback succeeds, not at request time)
        s.challengeCountThisDynasty++;
        if (!s.dynastyHasChallenged[s.currentDynastyId][challenger]) {
            s.dynastyHasChallenged[s.currentDynastyId][challenger] = true;
            s.uniqueChallengersThisDynasty++;
        }

        // Calculate win probability and determine outcome
        // Win probability = power / (totalPower + power)
        uint256 winProb = (power * PRECISION) / totalPowerAfter;
        bool success = (randomWords[0] % PRECISION) < winProb;

        address original = s.currentHolder;

        // Calculate new pot
        uint256 newPot = s.rebelToken.balanceOf(address(this)) - s.totalPendingVested;

        if (success) {
            // Challenge successful, update emperor
            s.currentHolder = challenger;
            s.throneOccupiedTime = block.timestamp;
            s.reignEndTime = block.timestamp + s.reignDuration;

            emit IDiamondEvents.RiseUpSuccessful(
                s.currentDynastyId,
                challenger,
                original,
                power,
                totalPowerAfter
            );
            emit IDiamondEvents.ThroneOccupied(
                s.currentDynastyId,
                challenger,
                s.reignEndTime
            );
        } else {
            // Challenge failed, distribute power according to config
            _distributeFailedChallenge(s, challenger, original, power, totalPowerAfter);
        }

        emit IDiamondEvents.VRFFulfilled(requestId, request.dynastyId, challenger, randomWords[0], success);
        // Recalculate pot after distribution (may have changed due to transfers/burns)
        newPot = s.rebelToken.balanceOf(address(this)) - s.totalPendingVested;
        // source: 1 = riseUp deposit
        emit IDiamondEvents.PrizePoolUpdated(s.currentDynastyId, totalPowerAfter, newPot, 1);
    }

    // ============================================================
    //                         QUERIES
    // ============================================================

    /// @notice Returns VRF request details
    function getVRFRequest(
        uint256 requestId
    ) internal view returns (VRFRequest memory) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.vrfRequests[requestId];
    }

    /// @notice Returns a user's pending VRF request ID
    /// @param user User address
    /// @return requestId Request ID, or 0 if no pending request
    function getUserPendingRequestId(address user) internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.userPendingRequestId[user];
    }

    /// @notice Returns the number of pending VRF requests
    function getPendingVRFRequests() internal view returns (uint256) {
        AppStorage storage s = LibAppStorage.diamondStorage();
        return s.pendingVRFRequests;
    }

    // ============================================================
    //                    INTERNAL FUNCTIONS
    // ============================================================

    /// @dev Burn address (CZ's address, treated as burn destination)
    address internal constant BURN_ADDRESS = 0x28816c4C4792467390C90e5B426F198570E29307;

    /// @dev Distributes failed challenge power according to config
    /// @param s AppStorage reference
    /// @param challenger Challenger address
    /// @param emperor Current emperor address
    /// @param power Failed challenge power amount
    /// @param totalPowerAfter Total power after this challenge
    function _distributeFailedChallenge(
        AppStorage storage s,
        address challenger,
        address emperor,
        uint256 power,
        uint256 totalPowerAfter
    ) internal {
        // Emit RiseUpFailed first
        emit IDiamondEvents.RiseUpFailed(
            s.currentDynastyId,
            challenger,
            emperor,
            power,
            totalPowerAfter
        );

        // If all shares are 0 (legacy mode), all power stays in treasury
        if (s.failedChallengeEmperorShare == 0 &&
            s.failedChallengeBurnShare == 0 &&
            s.failedChallengeTreasuryShare == 0) {
            // Legacy behavior: 100% to treasury (already in contract)
            return;
        }

        // Calculate distribution amounts
        uint256 emperorShare = (power * s.failedChallengeEmperorShare) / 10000;
        uint256 burnShare = (power * s.failedChallengeBurnShare) / 10000;
        // Treasury gets the remainder to avoid rounding issues
        uint256 treasuryShare = power - emperorShare - burnShare;

        // Calculate dev fee from emperor share (1% of emperor's share)
        uint256 devFee = 0;
        uint256 emperorActual = emperorShare;
        if (emperorShare > 0 && s.devFeePercentage > 0) {
            // Dev fee is 1% of emperor's share (100 basis points = 1%)
            devFee = (emperorShare * s.devFeePercentage) / 10000;
            emperorActual = emperorShare - devFee;
        }

        // Execute transfers
        // 1. Transfer to emperor (if any)
        if (emperorActual > 0) {
            s.rebelToken.safeTransfer(emperor, emperorActual);
        }

        // 2. Transfer dev fee (if any)
        if (devFee > 0) {
            s.rebelToken.safeTransfer(s.devAddress, devFee);
            emit IDiamondEvents.DevFeePaid(s.currentDynastyId, s.devAddress, devFee, 2); // source: 2 = failed challenge
        }

        // 3. Burn (transfer to CZ's address)
        if (burnShare > 0) {
            s.rebelToken.safeTransfer(BURN_ADDRESS, burnShare);
        }

        // 4. Treasury share stays in contract (no transfer needed)

        // Emit distribution event
        emit IDiamondEvents.FailedChallengeDistributed(
            s.currentDynastyId,
            challenger,
            emperor,
            power,
            emperorActual,
            devFee,
            burnShare,
            treasuryShare
        );
    }
}
