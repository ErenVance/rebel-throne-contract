// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

/**
 * @title IDiamondEvents
 * @notice Unified event declarations for RebelThrone
 * @dev All events are defined centrally; emit via IDiamondEvents.EventName() in libraries
 * @author Eren
 */
interface IDiamondEvents {
    // =========================================================================
    // LibGame Events
    // =========================================================================

    /// @notice New dynasty has started
    /// @param dynastyId Dynasty ID
    /// @param initialHolder First emperor
    event DynastyStarted(uint256 indexed dynastyId, address indexed initialHolder);

    /// @notice Challenge attempt
    /// @param dynastyId Dynasty ID
    /// @param challenger Challenger address
    /// @param currentHolder Current emperor
    /// @param powerAmount Power staked
    /// @param isFirst Whether this is the first challenger
    /// @param requestId VRF request ID (0 for first challenger)
    event RiseUpAttempt(
        uint256 indexed dynastyId,
        address indexed challenger,
        address indexed currentHolder,
        uint256 powerAmount,
        bool isFirst,
        uint256 requestId
    );

    /// @notice Challenge succeeded
    /// @param dynastyId Dynasty ID
    /// @param challenger Challenger address
    /// @param originalHolder Previous emperor
    /// @param power Power staked
    /// @param totalPower Total power after this stake
    event RiseUpSuccessful(
        uint256 indexed dynastyId,
        address indexed challenger,
        address indexed originalHolder,
        uint256 power,
        uint256 totalPower
    );

    /// @notice Challenge failed
    /// @param dynastyId Dynasty ID
    /// @param challenger Challenger address
    /// @param originalHolder Current emperor (unchanged)
    /// @param power Power staked
    /// @param totalPower Total power after this stake
    event RiseUpFailed(
        uint256 indexed dynastyId,
        address indexed challenger,
        address indexed originalHolder,
        uint256 power,
        uint256 totalPower
    );

    /// @notice Failed challenge power distributed
    /// @param dynastyId Dynasty ID
    /// @param challenger Challenger address
    /// @param emperor Emperor address
    /// @param totalPower Total power from failed challenge
    /// @param emperorAmount Amount sent to emperor (after dev fee)
    /// @param devAmount Amount sent to dev
    /// @param burnAmount Amount burned
    /// @param treasuryAmount Amount added to treasury
    event FailedChallengeDistributed(
        uint256 indexed dynastyId,
        address indexed challenger,
        address indexed emperor,
        uint256 totalPower,
        uint256 emperorAmount,
        uint256 devAmount,
        uint256 burnAmount,
        uint256 treasuryAmount
    );

    /// @notice Throne has been occupied
    /// @param dynastyId Dynasty ID
    /// @param newHolder New emperor
    /// @param endTime Defense period end time
    event ThroneOccupied(
        uint256 indexed dynastyId,
        address indexed newHolder,
        uint256 endTime
    );

    /// @notice Throne claimed successfully
    /// @param dynastyId Dynasty ID
    /// @param holder Winner
    /// @param immediateReward Immediate reward amount
    /// @param vestedAmount Vesting reward amount
    /// @param seedLeft Seed fund remaining
    event ThroneClaimed(
        uint256 indexed dynastyId,
        address indexed holder,
        uint256 immediateReward,
        uint256 vestedAmount,
        uint256 seedLeft
    );

    /// @notice BNB claimed by winner
    /// @param dynastyId Dynasty ID
    /// @param winner Winner address
    /// @param amount BNB amount claimed
    event BNBClaimed(
        uint256 indexed dynastyId,
        address indexed winner,
        uint256 amount
    );

    /// @notice Tokens deposited
    /// @param user User address
    /// @param amount Deposit amount
    /// @param dynastyId Dynasty ID
    event TokensDeposited(
        address indexed user,
        uint256 amount,
        uint256 indexed dynastyId
    );

    /// @notice VRF request initiated
    /// @param requestId VRF request ID
    /// @param dynastyId Dynasty ID
    /// @param challenger Challenger address
    /// @param power Power staked
    event VRFRequested(
        uint256 indexed requestId,
        uint256 indexed dynastyId,
        address indexed challenger,
        uint256 power
    );

    // =========================================================================
    // LibVRF Events
    // =========================================================================

    /// @notice VRF callback completed
    /// @param requestId VRF request ID
    /// @param dynastyId Dynasty ID
    /// @param challenger Challenger address
    /// @param randomness Random value received
    /// @param success Whether challenge succeeded
    event VRFFulfilled(
        uint256 indexed requestId,
        uint256 indexed dynastyId,
        address indexed challenger,
        uint256 randomness,
        bool success
    );

    /// @notice Tokens withdrawn (refund from cancelled challenge)
    /// @param user User address
    /// @param amount Withdrawal amount
    /// @param dynastyId Dynasty ID
    event TokensWithdrawn(
        address indexed user,
        uint256 amount,
        uint256 indexed dynastyId
    );

    /// @notice Challenge cancelled (user-initiated VRF request cancellation)
    /// @param requestId VRF request ID
    /// @param dynastyId Dynasty ID
    /// @param challenger Challenger address
    /// @param power Power refunded
    event ChallengeCancelled(
        uint256 indexed requestId,
        uint256 indexed dynastyId,
        address indexed challenger,
        uint256 power
    );

    /// @notice VRF request expired (dynasty ended before callback, auto-refund)
    /// @param requestId VRF request ID
    /// @param dynastyId Dynasty ID
    /// @param challenger Challenger address
    /// @param power Power refunded
    event VRFExpired(
        uint256 indexed requestId,
        uint256 indexed dynastyId,
        address indexed challenger,
        uint256 power
    );

    // =========================================================================
    // LibVesting Events
    // =========================================================================

    /// @notice Vesting round created for a dynasty
    /// @param dynastyId Dynasty ID
    /// @param winner Winner address
    /// @param totalAmount Total vesting amount
    /// @param dailyAmount Daily amount (first 4 days)
    /// @param lastDayAmount Last day amount (may differ due to rounding)
    event VestingRoundCreated(
        uint256 indexed dynastyId,
        address indexed winner,
        uint256 totalAmount,
        uint256 dailyAmount,
        uint256 lastDayAmount
    );

    /// @notice Vesting claimed from one or more dynasties
    /// @param winner Winner address
    /// @param dynastyIds Array of dynasty IDs claimed from
    /// @param amounts Array of amounts claimed from each dynasty
    /// @param totalClaimed Total amount claimed (after dev fee)
    /// @param devFee Dev fee deducted
    event VestingClaimed(
        address indexed winner,
        uint256[] dynastyIds,
        uint256[] amounts,
        uint256 totalClaimed,
        uint256 devFee
    );

    // =========================================================================
    // Tracking Events
    // =========================================================================

    /// @notice Prize pool updated
    /// @param dynastyId Dynasty ID
    /// @param amount Change amount
    /// @param newTotal New total amount
    /// @param source Source: 0=tax, 1=riseUp deposit, 2=seed fund
    event PrizePoolUpdated(
        uint256 indexed dynastyId,
        uint256 amount,
        uint256 newTotal,
        uint8 source
    );

    /// @notice Developer fee paid
    /// @param dynastyId Dynasty ID
    /// @param recipient Recipient address
    /// @param amount Fee amount
    /// @param source Source: 0=immediate reward, 1=vesting reward
    event DevFeePaid(
        uint256 indexed dynastyId,
        address indexed recipient,
        uint256 amount,
        uint8 source
    );

    // =========================================================================
    // LibAdmin Events
    // =========================================================================

    /// @notice Configuration updated
    /// @param param Parameter name
    /// @param value New value
    event ConfigUpdated(string indexed param, uint256 value);

    /// @notice Emergency action taken
    /// @param action Action name
    /// @param target Target address
    /// @param amount Amount involved
    event EmergencyAction(
        string indexed action,
        address indexed target,
        uint256 amount
    );

    /// @notice Default admin transferred
    /// @param previousAdmin Previous admin address
    /// @param newAdmin New admin address
    event DefaultAdminTransferred(
        address indexed previousAdmin,
        address indexed newAdmin
    );
}
