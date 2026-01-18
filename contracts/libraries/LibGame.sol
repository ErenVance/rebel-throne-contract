// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {AppStorage, LibAppStorage, VRFRequest, DynastyResult} from "../storage/AppStorage.sol";
import {LibErrors} from "./LibErrors.sol";
import {LibVesting} from "./LibVesting.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {IBinanceVRFCoordinator} from "../interfaces/IBinanceVRFCoordinator.sol";

/**
 * @title LibGame
 * @notice Core game logic - challenge, claim throne, cancel challenge
 * @dev All business logic lives here; facets only handle routing
 * @author Eren
 */
library LibGame {
    using SafeERC20 for IERC20;

    // ============================================================
    //                        CONSTANTS
    // ============================================================

    uint256 internal constant PRECISION = 1e18;
    uint32 internal constant NUM_WORDS = 1;
    /// @notice Blocks to wait before cancellation is allowed
    uint256 internal constant CANCEL_DELAY_BLOCKS = 10;
    /// @notice VRF fee in BNB (0.0005 BNB = 0.0001 service + ~0.0004 callback gas)
    uint256 internal constant VRF_FEE = 0.0005 ether;

    // ============================================================
    //                      CORE GAME LOGIC
    // ============================================================

    /// @notice Challenge the current emperor
    /// @param powerAmount Amount of power to stake
    /// @dev Power is added to totalPower only after VRF callback (when duel occurs)
    /// @dev Requires VRF_FEE (0.0001 BNB) to be sent with the transaction
    function riseUp(uint256 powerAmount) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();

        // Check VRF fee (required for all challenges, covers Binance Oracle VRF cost)
        if (msg.value < VRF_FEE) revert LibErrors.INSUFFICIENT_VRF_FEE();

        // Cannot challenge yourself
        if (msg.sender == s.currentHolder) revert LibErrors.CANNOT_CHALLENGE_SELF();

        // Check user has no pending request
        if (s.userPendingRequestId[msg.sender] != 0) revert LibErrors.HAS_PENDING_REQUEST();

        if (powerAmount < s.minPowerAmount) revert LibErrors.POWER_TOO_SMALL();

        // Calculate available pot (excluding pending vesting)
        uint256 availablePot = s.rebelToken.balanceOf(address(this)) - s.totalPendingVested;
        if (availablePot < s.minPotThreshold) {
            revert LibErrors.POT_TOO_SMALL();
        }

        // Transfer tokens (supports fee-on-transfer tokens)
        uint256 preBalance = s.rebelToken.balanceOf(address(this));
        s.rebelToken.safeTransferFrom(msg.sender, address(this), powerAmount);
        uint256 actualPower = s.rebelToken.balanceOf(address(this)) - preBalance;

        // Check minimum power percentage (based on current confirmed totalPower)
        uint256 projectedTotal = s.totalRebelPowerThisDynasty + actualPower;
        uint256 minRequired = (projectedTotal * s.minPowerPercentage) / 100;
        if (actualPower < minRequired) revert LibErrors.POWER_BELOW_MIN_PERCENTAGE();

        emit IDiamondEvents.TokensDeposited(msg.sender, actualPower, s.currentDynastyId);

        // Check if this is the first challenger (succeeds directly without VRF)
        if (firstRebellionCheck(s, actualPower)) {
            return;
        }

        // Request VRF
        requestVRF(s, msg.sender, actualPower);
    }

    /// @notice Cancel a challenge after VRF timeout and receive refund
    /// @param requestId VRF request ID to cancel
    /// @dev Must wait 10 blocks to prevent canceling normal VRF responses
    function cancelChallenge(uint256 requestId) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        VRFRequest storage request = s.vrfRequests[requestId];

        // Validate request
        if (request.challenger == address(0)) revert LibErrors.INVALID_VRF_REQUEST();
        if (request.challenger != msg.sender) revert LibErrors.NOT_CHALLENGER();
        if (request.fulfilled) revert LibErrors.VRF_ALREADY_FULFILLED();
        if (request.cancelled) revert LibErrors.ALREADY_CANCELLED();

        // Check cancel delay has passed
        if (block.number <= request.blockNumber + CANCEL_DELAY_BLOCKS) {
            revert LibErrors.CANCEL_TOO_EARLY();
        }

        // Mark as cancelled
        request.cancelled = true;

        // Update state
        s.pendingVRFRequests--;
        s.userPendingRequestId[msg.sender] = 0;

        // Refund tokens (duel didn't happen, not added to totalPower)
        uint256 power = request.powerAmount;
        s.rebelToken.safeTransfer(msg.sender, power);

        emit IDiamondEvents.ChallengeCancelled(requestId, request.dynastyId, msg.sender, power);
        emit IDiamondEvents.TokensWithdrawn(msg.sender, power, request.dynastyId);
    }

    /// @notice Claim the throne after defending for the required duration
    /// @dev Anyone can call, but rewards go to currentHolder
    /// @dev Can claim even with pending VRF requests; VRF callback auto-refunds expired requests
    function claimThrone() internal {
        AppStorage storage s = LibAppStorage.diamondStorage();

        address winner = s.currentHolder;
        uint256 dynastyId = s.currentDynastyId;

        if (winner == address(0)) revert LibErrors.NO_CURRENT_HOLDER();
        if (block.timestamp < s.reignEndTime) revert LibErrors.REIGN_NOT_ENDED();

        // Note: No longer checking pendingVRFRequests
        // If there are pending requests, VRF callback detects dynasty has ended and auto-refunds

        // Calculate available pot (excluding pending vesting)
        uint256 pot = s.rebelToken.balanceOf(address(this)) - s.totalPendingVested;
        if (pot == 0) revert LibErrors.POT_EMPTY();

        // Update state first (CEI pattern)
        s.currentDynastyId += 1;
        s.currentHolder = address(0);
        s.throneOccupiedTime = 0;
        s.reignEndTime = 0;
        s.totalRebelPowerThisDynasty = 0;
        s.challengeCountThisDynasty = 0;
        s.uniqueChallengersThisDynasty = 0;

        // Calculate reward distribution
        uint256 reward = (pot * 95) / 100;
        uint256 seed = pot - reward;

        uint256 immediate = reward / 2;
        uint256 vested = reward - immediate;

        // Deduct developer fee
        uint256 devReward = (immediate * s.devFeePercentage) / 10000;
        uint256 immediateToWinner = immediate - devReward;

        // Transfer tokens
        s.rebelToken.safeTransfer(winner, immediateToWinner);
        if (devReward > 0) {
            s.rebelToken.safeTransfer(s.devAddress, devReward);
            emit IDiamondEvents.DevFeePaid(dynastyId, s.devAddress, devReward, 0);
        }

        // Setup dynasty-level vesting record
        LibVesting.setupDynastyVesting(s, winner, vested, dynastyId);

        // Track total pending vesting
        s.totalPendingVested += vested;

        // Record dynasty result
        s.dynastyResults[dynastyId] = DynastyResult({
            winner: winner,
            claimTime: uint64(block.timestamp),
            originalHolder: winner,
            rewardAmount: reward
        });

        emit IDiamondEvents.ThroneClaimed(dynastyId, winner, immediate, vested, seed);

        // Transfer 50% of BNB to winner (remaining 50% stays for next dynasty bootstrap)
        uint256 bnbBalance = address(this).balance;
        if (bnbBalance > 0) {
            uint256 bnbReward = bnbBalance / 2;
            if (bnbReward > 0) {
                (bool success, ) = winner.call{value: bnbReward}("");
                if (success) {
                    emit IDiamondEvents.BNBClaimed(dynastyId, winner, bnbReward);
                }
                // If BNB transfer fails, continue without reverting
                // Admin can withdraw BNB manually later
            }
        }
    }

    // ============================================================
    //                      INTERNAL FUNCTIONS
    // ============================================================

    /// @dev Checks if this is the first challenger of the dynasty
    /// @notice First challenger succeeds directly without VRF
    function firstRebellionCheck(
        AppStorage storage s,
        uint256 actualPower
    ) internal returns (bool) {
        if (s.currentHolder == address(0) && s.totalRebelPowerThisDynasty == 0) {
            // First challenger, succeeds directly
            s.currentHolder = msg.sender;
            s.throneOccupiedTime = block.timestamp;
            s.reignEndTime = block.timestamp + s.reignDuration;
            s.totalRebelPowerThisDynasty = actualPower;
            s.dynastyUserCumulativePower[s.currentDynastyId][msg.sender] = actualPower;

            // Update challenge stats
            s.challengeCountThisDynasty = 1;
            s.uniqueChallengersThisDynasty = 1;
            s.dynastyHasChallenged[s.currentDynastyId][msg.sender] = true;

            // Calculate new prize pool
            uint256 newPot = s.rebelToken.balanceOf(address(this)) - s.totalPendingVested;

            emit IDiamondEvents.DynastyStarted(s.currentDynastyId, msg.sender);
            emit IDiamondEvents.RiseUpAttempt(
                s.currentDynastyId,
                msg.sender,
                address(0),
                actualPower,
                true,
                0
            );
            emit IDiamondEvents.RiseUpSuccessful(
                s.currentDynastyId,
                msg.sender,
                address(0),
                actualPower,
                actualPower
            );
            emit IDiamondEvents.ThroneOccupied(s.currentDynastyId, msg.sender, s.reignEndTime);
            emit IDiamondEvents.PrizePoolUpdated(s.currentDynastyId, actualPower, newPot, 1);

            return true;
        }
        return false;
    }

    /// @dev Initiates a VRF request using Binance Oracle
    /// @notice Power is locked at this point but not added to totalPower until callback
    /// @notice Requires VRF_FEE (0.0001 BNB) to be sent with the transaction
    function requestVRF(
        AppStorage storage s,
        address challenger,
        uint256 actualPower
    ) internal {
        // Deposit VRF fee to subscription
        IBinanceVRFCoordinator(s.vrfCoordinator).deposit{value: VRF_FEE}(s.subscriptionId);

        // Request random words from Binance Oracle VRF
        uint256 requestId = IBinanceVRFCoordinator(s.vrfCoordinator).requestRandomWords(
            s.keyHash,
            s.subscriptionId,
            s.requestConfirmations,
            s.callbackGasLimit,
            NUM_WORDS
        );

        // Record VRF request (power locked, awaiting callback)
        s.vrfRequests[requestId] = VRFRequest({
            challenger: challenger,
            fulfilled: false,
            cancelled: false,
            powerAmount: actualPower,
            totalPower: s.totalRebelPowerThisDynasty,
            timestamp: uint64(block.timestamp),
            dynastyId: uint64(s.currentDynastyId),
            blockNumber: uint64(block.number)
        });

        // Update pending state
        s.pendingVRFRequests++;
        s.userPendingRequestId[challenger] = requestId;

        // Note: Challenge stats (challengeCountThisDynasty, uniqueChallengersThisDynasty)
        // are updated in LibVRF.fulfillRandomWords after VRF callback succeeds

        emit IDiamondEvents.RiseUpAttempt(
            s.currentDynastyId,
            challenger,
            s.currentHolder,
            actualPower,
            false,
            requestId
        );
        emit IDiamondEvents.VRFRequested(requestId, s.currentDynastyId, challenger, actualPower);
    }
}
