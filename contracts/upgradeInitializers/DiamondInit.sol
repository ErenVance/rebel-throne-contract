// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {LibDiamond} from "../diamond/libraries/LibDiamond.sol";
import {LibAppStorage, AppStorage} from "../storage/AppStorage.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {IDiamondCut} from "../diamond/interfaces/IDiamondCut.sol";
import {IDiamondLoupe} from "../diamond/interfaces/IDiamondLoupe.sol";
import {IERC173} from "../diamond/interfaces/IERC173.sol";
import {IERC165} from "../diamond/interfaces/IERC165.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

/**
 * @title DiamondInit
 * @notice Diamond initialization contract
 * @dev Called once via diamondCut delegatecall during deployment
 */
contract DiamondInit {
    // ============================================================
    //                         ERRORS
    // ============================================================

    error INVALID_TOKEN();
    error INVALID_VRF_COORDINATOR();
    error INVALID_ADMIN();
    error INVALID_DEV_ADDRESS();
    error INVALID_CONFIG();
    error INVALID_SHARE_CONFIG();

    // ============================================================
    //                      INIT PARAMS
    // ============================================================

    struct InitParams {
        // Token config
        address rebelToken;
        // Admin config
        address initialAdmin;
        address devAddress;
        uint256 devFeePercentage;
        // Game config
        uint256 minPotThreshold;
        uint256 minPowerAmount;
        uint256 minPowerPercentage;
        uint256 reignDuration; // Defense duration in seconds (default: 3600)
        uint256 vestingInterval; // Vesting claim interval in seconds (default: 86400 = 1 day)
        // Failed challenge distribution config (basis points, must sum to 10000 or all be 0)
        uint256 failedChallengeEmperorShare; // Share to emperor (e.g., 3000 = 30%)
        uint256 failedChallengeBurnShare; // Share to burn (e.g., 1000 = 10%)
        uint256 failedChallengeTreasuryShare; // Share to treasury (e.g., 6000 = 60%)
        // VRF config (Binance Oracle)
        address vrfCoordinator;
        bytes32 keyHash;
        uint64 subscriptionId;
        uint32 callbackGasLimit;
        uint16 requestConfirmations;
    }

    // ============================================================
    //                      INITIALIZATION
    // ============================================================

    /// @notice Initializes the Diamond
    /// @param params Initialization parameters
    /// @dev Can only be called once via diamondCut
    function init(InitParams calldata params) external {
        // Validate parameters
        if (params.rebelToken == address(0)) revert INVALID_TOKEN();
        if (params.vrfCoordinator == address(0)) revert INVALID_VRF_COORDINATOR();
        if (params.initialAdmin == address(0)) revert INVALID_ADMIN();
        if (params.devAddress == address(0)) revert INVALID_DEV_ADDRESS();
        if (params.devFeePercentage > 1000) revert INVALID_CONFIG(); // max 10%
        // minPotThreshold can be 0 (no minimum, game can start immediately)
        if (params.minPowerAmount == 0) revert INVALID_CONFIG();
        if (params.minPowerPercentage == 0 || params.minPowerPercentage > 100) {
            revert INVALID_CONFIG();
        }
        if (params.reignDuration == 0) revert INVALID_CONFIG();
        if (params.vestingInterval < 60) revert INVALID_CONFIG(); // minimum 60 seconds

        // Validate failed challenge shares (must sum to 10000 or all be 0)
        bool allZero = params.failedChallengeEmperorShare == 0 &&
            params.failedChallengeBurnShare == 0 &&
            params.failedChallengeTreasuryShare == 0;
        if (!allZero) {
            if (
                params.failedChallengeEmperorShare +
                    params.failedChallengeBurnShare +
                    params.failedChallengeTreasuryShare !=
                10000
            ) {
                revert INVALID_SHARE_CONFIG();
            }
        }

        // Set ERC-165 interface support
        LibDiamond.DiamondStorage storage ds = LibDiamond.diamondStorage();
        ds.supportedInterfaces[type(IERC165).interfaceId] = true;
        ds.supportedInterfaces[type(IDiamondCut).interfaceId] = true;
        ds.supportedInterfaces[type(IDiamondLoupe).interfaceId] = true;
        ds.supportedInterfaces[type(IERC173).interfaceId] = true;

        // Initialize AppStorage
        AppStorage storage s = LibAppStorage.diamondStorage();

        // Token config
        s.rebelToken = IERC20(params.rebelToken);

        // Admin config
        s.devAddress = params.devAddress;
        s.devFeePercentage = uint16(params.devFeePercentage);

        // Game config
        s.minPotThreshold = params.minPotThreshold;
        s.minPowerAmount = params.minPowerAmount;
        s.minPowerPercentage = uint8(params.minPowerPercentage);
        s.reignDuration = uint32(params.reignDuration);

        // Failed challenge distribution config
        s.failedChallengeEmperorShare = uint16(params.failedChallengeEmperorShare);
        s.failedChallengeBurnShare = uint16(params.failedChallengeBurnShare);
        s.failedChallengeTreasuryShare = uint16(params.failedChallengeTreasuryShare);

        // VRF config
        s.vrfCoordinator = params.vrfCoordinator;
        s.keyHash = params.keyHash;
        s.subscriptionId = params.subscriptionId;
        s.callbackGasLimit = params.callbackGasLimit;
        s.requestConfirmations = params.requestConfirmations;

        // Game state initialization
        s.currentDynastyId = 1;
        s.version = 1;
        s.vestingInterval = uint32(params.vestingInterval);

        // Role initialization
        LibAccessControl._setRole(LibAccessControl.DEFAULT_ADMIN_ROLE, params.initialAdmin, true);
        LibAccessControl._setRole(LibAccessControl.ADMIN_ROLE, params.initialAdmin, true);
        LibAccessControl._setRole(LibAccessControl.UPGRADER_ROLE, params.initialAdmin, true);
    }
}
