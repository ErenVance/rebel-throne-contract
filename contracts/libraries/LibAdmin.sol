// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {AppStorage, LibAppStorage} from "../storage/AppStorage.sol";
import {LibAccessControl} from "./LibAccessControl.sol";
import {LibPausable} from "./LibPausable.sol";
import {LibErrors} from "./LibErrors.sol";
import {IDiamondEvents} from "../interfaces/IDiamondEvents.sol";

/**
 * @title LibAdmin
 * @notice Admin configuration logic
 * @dev All admin-related business logic lives here
 * @author Eren
 */
library LibAdmin {
    // ============================================================
    //                      CONFIGURATION
    // ============================================================

    /// @notice Sets the minimum pot threshold
    /// @param newValue New threshold (0 = no minimum, game can start immediately)
    function setMinPotThreshold(uint256 newValue) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.minPotThreshold = newValue;
        emit IDiamondEvents.ConfigUpdated("minPotThreshold", newValue);
    }

    /// @notice Sets the minimum power amount
    function setMinPowerAmount(uint256 newValue) internal {
        if (newValue == 0) revert LibErrors.INVALID_CONFIG();
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.minPowerAmount = newValue;
        emit IDiamondEvents.ConfigUpdated("minPowerAmount", newValue);
    }

    /// @notice Sets the minimum power percentage
    function setMinPowerPercentage(uint256 newValue) internal {
        if (newValue == 0 || newValue > 100) revert LibErrors.INVALID_CONFIG();
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.minPowerPercentage = uint8(newValue);
        emit IDiamondEvents.ConfigUpdated("minPowerPercentage", newValue);
    }

    /// @notice Sets the developer fee percentage
    /// @param newDevFeePercentage New percentage in basis points (max 1000 = 10%)
    function setDevFeePercentage(uint256 newDevFeePercentage) internal {
        if (newDevFeePercentage > 1000) revert LibErrors.FEE_TOO_HIGH();
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.devFeePercentage = uint16(newDevFeePercentage);
        emit IDiamondEvents.ConfigUpdated("devFeePercentage", newDevFeePercentage);
    }

    /// @notice Sets the developer address
    function setDevAddress(address newDevAddress) internal {
        if (newDevAddress == address(0)) revert LibErrors.INVALID_ADDRESS();
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.devAddress = newDevAddress;
        emit IDiamondEvents.ConfigUpdated("devAddress", uint256(uint160(newDevAddress)));
    }

    /// @notice Updates VRF configuration (Binance Oracle)
    function updateVRFConfig(
        uint64 newSubId,
        bytes32 newKeyHash,
        uint32 newCallbackGasLimit,
        uint16 newConfirmations
    ) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.subscriptionId = newSubId;
        s.keyHash = newKeyHash;
        s.callbackGasLimit = newCallbackGasLimit;
        s.requestConfirmations = newConfirmations;
        emit IDiamondEvents.ConfigUpdated("VRFConfig", 0);
    }

    /// @notice Sets the VRF coordinator address (for testing/emergency only)
    function setVRFCoordinator(address newCoordinator) internal {
        if (newCoordinator == address(0)) revert LibErrors.INVALID_ADDRESS();
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.vrfCoordinator = newCoordinator;
        emit IDiamondEvents.ConfigUpdated("vrfCoordinator", uint256(uint160(newCoordinator)));
    }

    /// @notice Sets the vesting interval in seconds
    /// @param newInterval New interval (minimum 60 seconds for testing, default 86400 = 1 day)
    /// @dev Use 60-300 seconds for testnet, 86400 for mainnet
    function setVestingInterval(uint256 newInterval) internal {
        if (newInterval < 60) revert LibErrors.INVALID_CONFIG(); // Minimum 1 minute
        AppStorage storage s = LibAppStorage.diamondStorage();
        s.vestingInterval = uint32(newInterval);
        emit IDiamondEvents.ConfigUpdated("vestingInterval", newInterval);
    }

    /// @notice Sets the failed challenge distribution shares
    /// @param emperorShare Share to emperor (basis points, e.g., 3000 = 30%)
    /// @param burnShare Share to burn (basis points, e.g., 1000 = 10%)
    /// @param treasuryShare Share to treasury (basis points, e.g., 6000 = 60%)
    /// @dev All three must sum to 10000 (100%), or all be 0 (legacy mode)
    function setFailedChallengeShares(
        uint256 emperorShare,
        uint256 burnShare,
        uint256 treasuryShare
    ) internal {
        AppStorage storage s = LibAppStorage.diamondStorage();

        // Allow all zeros (legacy mode: 100% to treasury)
        if (emperorShare == 0 && burnShare == 0 && treasuryShare == 0) {
            s.failedChallengeEmperorShare = 0;
            s.failedChallengeBurnShare = 0;
            s.failedChallengeTreasuryShare = 0;
            emit IDiamondEvents.ConfigUpdated("failedChallengeShares", 0);
            return;
        }

        // Otherwise, must sum to 10000
        if (emperorShare + burnShare + treasuryShare != 10000) {
            revert LibErrors.INVALID_SHARE_CONFIG();
        }

        s.failedChallengeEmperorShare = uint16(emperorShare);
        s.failedChallengeBurnShare = uint16(burnShare);
        s.failedChallengeTreasuryShare = uint16(treasuryShare);

        // Encode shares as single value for event (emperor|burn|treasury)
        uint256 encoded = (emperorShare << 32) | (burnShare << 16) | treasuryShare;
        emit IDiamondEvents.ConfigUpdated("failedChallengeShares", encoded);
    }

    // ============================================================
    //                      BNB MANAGEMENT
    // ============================================================

    /// @notice Withdraws accumulated BNB to admin
    /// @param to Recipient address
    /// @param amount Amount to withdraw (0 = all)
    function withdrawBNB(address to, uint256 amount) internal {
        if (to == address(0)) revert LibErrors.INVALID_ADDRESS();
        uint256 balance = address(this).balance;
        uint256 toWithdraw = amount == 0 ? balance : amount;
        if (toWithdraw > balance) revert LibErrors.INVALID_CONFIG();
        (bool success, ) = to.call{value: toWithdraw}("");
        require(success, "BNB transfer failed");
        emit IDiamondEvents.EmergencyAction("withdrawBNB", to, toWithdraw);
    }

    // ============================================================
    //                      PAUSE CONTROL
    // ============================================================

    /// @notice Pauses the contract
    function pause() internal {
        LibPausable._pause();
        emit IDiamondEvents.EmergencyAction("pause", address(0), 0);
    }

    /// @notice Unpauses the contract
    function unpause() internal {
        LibPausable._unpause();
        emit IDiamondEvents.EmergencyAction("unpause", address(0), 0);
    }

    // ============================================================
    //                      ROLE MANAGEMENT
    // ============================================================

    /// @notice Grants the admin role
    function grantAdminRole(address account) internal {
        if (account == address(0)) revert LibErrors.INVALID_ADDRESS();
        LibAccessControl._grantRole(LibAccessControl.ADMIN_ROLE, account);
    }

    /// @notice Revokes the admin role
    function revokeAdminRole(address account) internal {
        if (account == address(0)) revert LibErrors.INVALID_ADDRESS();
        LibAccessControl._revokeRole(LibAccessControl.ADMIN_ROLE, account);
    }

    /// @notice Grants the upgrader role
    function grantUpgraderRole(address account) internal {
        if (account == address(0)) revert LibErrors.INVALID_ADDRESS();
        LibAccessControl._grantRole(LibAccessControl.UPGRADER_ROLE, account);
    }

    /// @notice Revokes the upgrader role
    function revokeUpgraderRole(address account) internal {
        if (account == address(0)) revert LibErrors.INVALID_ADDRESS();
        LibAccessControl._revokeRole(LibAccessControl.UPGRADER_ROLE, account);
    }

    /// @notice Transfers the default admin role
    function transferDefaultAdmin(address newAdmin) internal {
        if (newAdmin == address(0)) revert LibErrors.INVALID_ADDRESS();
        LibAccessControl._grantRole(LibAccessControl.DEFAULT_ADMIN_ROLE, newAdmin);
        LibAccessControl._revokeRole(LibAccessControl.DEFAULT_ADMIN_ROLE, msg.sender);
        emit IDiamondEvents.DefaultAdminTransferred(msg.sender, newAdmin);
    }
}
