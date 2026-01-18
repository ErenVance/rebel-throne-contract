// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {Modifiers} from "./Modifiers.sol";
import {LibAdmin} from "../libraries/LibAdmin.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {LibPausable} from "../libraries/LibPausable.sol";

/**
 * @title AdminFacet
 * @notice Admin entry point - configuration, roles, and pause control
 * @dev Facet handles routing only; all logic lives in LibAdmin
 * @author Eren
 */
contract AdminFacet is Modifiers {
    // ============================================================
    //                      CONFIGURATION
    // ============================================================

    /// @notice Sets the minimum pot threshold
    function setMinPotThreshold(
        uint256 newValue
    ) external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.setMinPotThreshold(newValue);
    }

    /// @notice Sets the minimum power amount
    function setMinPowerAmount(
        uint256 newValue
    ) external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.setMinPowerAmount(newValue);
    }

    /// @notice Sets the minimum power percentage
    function setMinPowerPercentage(
        uint256 newValue
    ) external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.setMinPowerPercentage(newValue);
    }

    /// @notice Sets the developer fee percentage
    /// @param newDevFeePercentage New percentage in basis points (max 1000 = 10%)
    function setDevFeePercentage(
        uint256 newDevFeePercentage
    ) external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.setDevFeePercentage(newDevFeePercentage);
    }

    /// @notice Sets the developer address
    function setDevAddress(
        address newDevAddress
    ) external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.setDevAddress(newDevAddress);
    }

    /// @notice Updates VRF configuration (Binance Oracle)
    function updateVRFConfig(
        uint64 newSubId,
        bytes32 newKeyHash,
        uint32 newCallbackGasLimit,
        uint16 newConfirmations
    ) external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.updateVRFConfig(newSubId, newKeyHash, newCallbackGasLimit, newConfirmations);
    }

    /// @notice Sets the VRF coordinator address (for testing/emergency only)
    function setVRFCoordinator(
        address newCoordinator
    ) external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.setVRFCoordinator(newCoordinator);
    }

    /// @notice Sets the vesting interval in seconds
    /// @param newInterval New interval (minimum 60 seconds, default 86400 = 1 day)
    /// @dev Use 60-300 seconds for testnet testing, 86400 for mainnet
    function setVestingInterval(
        uint256 newInterval
    ) external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.setVestingInterval(newInterval);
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
    ) external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.setFailedChallengeShares(emperorShare, burnShare, treasuryShare);
    }

    // ============================================================
    //                      BNB MANAGEMENT
    // ============================================================

    /// @notice Withdraws accumulated BNB (from VRF fees) to specified address
    /// @param to Recipient address
    /// @param amount Amount to withdraw (0 = all)
    function withdrawBNB(
        address to,
        uint256 amount
    ) external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.withdrawBNB(to, amount);
    }

    // ============================================================
    //                      PAUSE CONTROL
    // ============================================================

    /// @notice Pauses the contract
    function pause() external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.pause();
    }

    /// @notice Unpauses the contract
    function unpause() external onlyRole(LibAccessControl.ADMIN_ROLE) {
        LibAdmin.unpause();
    }

    // ============================================================
    //                      ROLE MANAGEMENT
    // ============================================================

    /// @notice Grants the admin role
    function grantAdminRole(
        address account
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.grantAdminRole(account);
    }

    /// @notice Revokes the admin role
    function revokeAdminRole(
        address account
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.revokeAdminRole(account);
    }

    /// @notice Grants the upgrader role
    function grantUpgraderRole(
        address account
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.grantUpgraderRole(account);
    }

    /// @notice Revokes the upgrader role
    function revokeUpgraderRole(
        address account
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.revokeUpgraderRole(account);
    }

    /// @notice Transfers the default admin role
    function transferDefaultAdmin(
        address newAdmin
    ) external onlyRole(LibAccessControl.DEFAULT_ADMIN_ROLE) {
        LibAdmin.transferDefaultAdmin(newAdmin);
    }

    // ============================================================
    //                         QUERIES
    // ============================================================

    /// @notice Checks if an account has a role
    function hasRole(bytes32 role, address account) external view returns (bool) {
        return LibAccessControl.hasRole(role, account);
    }

    /// @notice Returns whether the contract is paused
    function paused() external view returns (bool) {
        return LibPausable.paused();
    }

    /// @notice Returns when the contract was paused
    function pausedAt() external view returns (uint64) {
        return LibPausable.pausedAt();
    }
}
