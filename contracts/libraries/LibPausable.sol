// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {LibErrors} from "./LibErrors.sol";

/**
 * @title LibPausable
 * @notice Pausable module with isolated diamond storage
 * @dev Based on OpenZeppelin PausableUpgradeable, using a dedicated storage slot
 */
library LibPausable {
    // ============================================================
    //                        STORAGE
    // ============================================================

    /// @notice Storage slot location
    bytes32 internal constant STORAGE_SLOT =
        keccak256("rebelthrone.pausable.storage");

    struct PausableStorage {
        bool paused;      // Whether paused
        uint64 pausedAt;  // Timestamp when paused
    }

    // ============================================================
    //                         EVENTS
    // ============================================================

    /// @notice Emitted when the contract is paused
    event Paused(address account);

    /// @notice Emitted when the contract is unpaused
    event Unpaused(address account);

    // ============================================================
    //                     STORAGE ACCESS
    // ============================================================

    function _storage() private pure returns (PausableStorage storage s) {
        bytes32 slot = STORAGE_SLOT;
        assembly {
            s.slot := slot
        }
    }

    // ============================================================
    //                         QUERIES
    // ============================================================

    /// @notice Returns whether the contract is paused
    function paused() internal view returns (bool) {
        return _storage().paused;
    }

    /// @notice Returns when the contract was paused
    function pausedAt() internal view returns (uint64) {
        return _storage().pausedAt;
    }

    // ============================================================
    //                       VALIDATION
    // ============================================================

    /// @notice Reverts if the contract is paused
    function _requireNotPaused() internal view {
        if (paused()) {
            revert LibErrors.PAUSED();
        }
    }

    /// @notice Reverts if the contract is not paused
    function _requirePaused() internal view {
        if (!paused()) {
            revert LibErrors.NOT_PAUSED();
        }
    }

    // ============================================================
    //                     STATE CHANGES
    // ============================================================

    /// @notice Pauses the contract
    function _pause() internal {
        _requireNotPaused();
        PausableStorage storage s = _storage();
        s.paused = true;
        s.pausedAt = uint64(block.timestamp);
        emit Paused(msg.sender);
    }

    /// @notice Unpauses the contract
    function _unpause() internal {
        _requirePaused();
        PausableStorage storage s = _storage();
        s.paused = false;
        s.pausedAt = 0;
        emit Unpaused(msg.sender);
    }
}
