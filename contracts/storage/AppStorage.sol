// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title VRFRequest
 * @notice VRF request struct (optimized packing)
 * @dev Packed into 4 slots instead of 8
 */
struct VRFRequest {
    // Slot 1: address + flags
    address challenger;     // 20 bytes
    bool fulfilled;         // 1 byte
    bool cancelled;         // 1 byte
    // 10 bytes remaining

    // Slot 2
    uint256 powerAmount;    // 32 bytes

    // Slot 3
    uint256 totalPower;     // 32 bytes

    // Slot 4: packed timestamps and IDs
    uint64 timestamp;       // 8 bytes (enough until year 584 billion)
    uint64 dynastyId;       // 8 bytes
    uint64 blockNumber;     // 8 bytes
    // 8 bytes remaining
}

/**
 * @title DynastyResult
 * @notice Dynasty result struct (optimized packing)
 * @dev Packed into 3 slots instead of 4
 */
struct DynastyResult {
    // Slot 1
    address winner;         // 20 bytes
    uint64 claimTime;       // 8 bytes
    // 4 bytes remaining

    // Slot 2
    address originalHolder; // 20 bytes
    // 12 bytes remaining

    // Slot 3
    uint256 rewardAmount;   // 32 bytes
}

/**
 * @title VestingRecord
 * @notice Vesting record for a single dynasty win (round-level storage)
 * @dev Each dynasty has its own independent vesting record
 * @dev Each portion can only be claimed once per vestingInterval after the previous claim
 */
struct VestingRecord {
    // Slot 1: packed address + timestamps + portions
    address winner;           // 20 bytes - reward recipient
    uint64 createdAt;         // 8 bytes - vesting start time
    uint32 claimedPortions;   // 4 bytes - already claimed portions (0-5)
    // Total: 32 bytes (perfect!)

    // Slot 2: packed last claim time
    uint64 lastClaimTime;     // 8 bytes - last claim timestamp (for per-portion timing)
    // 24 bytes remaining (can add more fields later)

    // Slot 3
    uint256 totalAmount;      // 32 bytes - total vesting amount

    // Slot 4
    uint256 dailyAmount;      // 32 bytes - amount per day (first 4 days)

    // Slot 5
    uint256 lastDayAmount;    // 32 bytes - amount on last day (handles rounding)

    // Slot 6
    uint256 claimedAmount;    // 32 bytes - total amount already claimed
}

/**
 * @title AppStorage
 * @notice RebelThrone application storage - Diamond Storage pattern
 * @dev Optimized for gas efficiency through tight packing
 *
 * Storage Layout:
 * - Slot 1-2: Addresses packed with small configs
 * - Slot 3-4: VRF config (tightly packed)
 * - Slot 5+: uint256 values and mappings
 *
 * Note: The following modules use isolated Diamond Storage:
 * - LibAccessControl (role management)
 * - LibPausable (pause state)
 * - Modifiers.nonReentrant (reentrancy guard)
 */
struct AppStorage {
    // ============================================================
    //                 SLOT 1: Token + packed small values
    // ============================================================

    /// @notice Token contract address (20 bytes)
    IERC20 rebelToken;
    /// @notice Developer fee in basis points, max 1000 = 10% (2 bytes)
    uint16 devFeePercentage;
    /// @notice Minimum power percentage, max 100 (1 byte)
    uint8 minPowerPercentage;
    /// @notice Contract version (2 bytes)
    uint16 version;
    /// @notice Number of pending VRF requests (4 bytes, max ~4 billion)
    uint32 pendingVRFRequests;
    /// @notice Number of challenges this dynasty (4 bytes)
    uint32 challengeCountThisDynasty;
    // Total: 20 + 2 + 1 + 2 + 4 + 4 = 33 bytes -> needs 2 slots, but close

    // ============================================================
    //                 SLOT 2: Dev address + failed challenge config
    // ============================================================

    /// @notice Developer address (20 bytes)
    address devAddress;
    /// @notice Share to emperor on failed challenge, basis points (2 bytes)
    uint16 failedChallengeEmperorShare;
    /// @notice Share to burn on failed challenge, basis points (2 bytes)
    uint16 failedChallengeBurnShare;
    /// @notice Share to treasury on failed challenge, basis points (2 bytes)
    uint16 failedChallengeTreasuryShare;
    /// @notice Number of unique challengers this dynasty (4 bytes)
    uint32 uniqueChallengersThisDynasty;
    // Total: 20 + 2 + 2 + 2 + 4 = 30 bytes

    // ============================================================
    //                 SLOT 3: VRF Coordinator + subscription config
    // ============================================================

    /// @notice VRF coordinator address (20 bytes)
    address vrfCoordinator;
    /// @notice VRF subscription ID - Binance Oracle uses uint64 (8 bytes)
    uint64 subscriptionId;
    /// @notice VRF callback gas limit (4 bytes)
    uint32 callbackGasLimit;
    // Total: 20 + 8 + 4 = 32 bytes (perfect!)

    // ============================================================
    //                 SLOT 4: Current holder + time configs
    // ============================================================

    /// @notice Current throne holder (20 bytes)
    address currentHolder;
    /// @notice VRF request confirmations (2 bytes)
    uint16 requestConfirmations;
    /// @notice Defense duration in seconds (4 bytes, max ~136 years)
    uint32 reignDuration;
    /// @notice Vesting claim interval in seconds (4 bytes)
    uint32 vestingInterval;
    // Total: 20 + 2 + 4 + 4 = 30 bytes

    // ============================================================
    //                 SLOT 5: VRF key hash
    // ============================================================

    /// @notice VRF key hash (32 bytes)
    bytes32 keyHash;

    // ============================================================
    //                 SLOT 6-12: uint256 values (1 slot each)
    // ============================================================

    /// @notice Minimum pot threshold (minimum pool required to start game)
    uint256 minPotThreshold;
    /// @notice Minimum power stake amount
    uint256 minPowerAmount;
    /// @notice Current dynasty ID, starts at 1
    uint256 currentDynastyId;
    /// @notice Time when throne was occupied
    uint256 throneOccupiedTime;
    /// @notice Defense period end time
    uint256 reignEndTime;
    /// @notice Total power staked this dynasty
    uint256 totalRebelPowerThisDynasty;
    /// @notice Total pending vesting rewards for all users
    /// @dev Used to calculate actual prize pool: balanceOf(this) - totalPendingVested
    uint256 totalPendingVested;

    // ============================================================
    //                 MAPPINGS (each mapping pointer = 1 slot)
    // ============================================================

    /// @notice VRF request mapping: requestId => VRFRequest
    mapping(uint256 => VRFRequest) vrfRequests;
    /// @notice User pending VRF request ID: user => requestId
    /// @dev 0 means no pending request; limits users to one pending request
    mapping(address => uint256) userPendingRequestId;
    /// @notice User cumulative power: dynastyId => user => power
    mapping(uint256 => mapping(address => uint256)) dynastyUserCumulativePower;
    /// @notice Dynasty results: dynastyId => DynastyResult
    mapping(uint256 => DynastyResult) dynastyResults;
    /// @notice Dynasty vesting records: dynastyId => VestingRecord
    /// @dev Each dynasty has its own independent vesting schedule
    mapping(uint256 => VestingRecord) dynastyVestingRecords;
    /// @notice User winning dynasties: user => dynastyIds[]
    /// @dev Tracks all dynasties where user won, for batch claiming
    mapping(address => uint256[]) userWinningDynasties;
    /// @notice Whether user has challenged in dynasty: dynastyId => user => hasChallenged
    mapping(uint256 => mapping(address => bool)) dynastyHasChallenged;
}

/**
 * @title LibAppStorage
 * @notice AppStorage access library
 * @dev Uses Diamond Storage pattern
 */
library LibAppStorage {
    /// @notice Storage slot location
    bytes32 constant APP_STORAGE_POSITION =
        keccak256("rebelthrone.app.storage");

    /// @notice Returns the AppStorage pointer
    function diamondStorage() internal pure returns (AppStorage storage ds) {
        bytes32 slot = APP_STORAGE_POSITION;
        assembly {
            ds.slot := slot
        }
    }
}
