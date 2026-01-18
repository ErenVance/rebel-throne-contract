// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {LibPausable} from "../libraries/LibPausable.sol";
import {LibAccessControl} from "../libraries/LibAccessControl.sol";
import {LibErrors} from "../libraries/LibErrors.sol";
import {LibAppStorage, AppStorage} from "../storage/AppStorage.sol";

/**
 * @title Modifiers
 * @notice Base contract providing common modifiers for all facets
 * @dev All facets access storage via LibAppStorage.diamondStorage()
 * @author RebelThrone Team (ReentrancyGuard based on Solady by Vectorized)
 */
contract Modifiers {
    // ============================================================
    //                        ERRORS
    // ============================================================

    /// @dev Reentrant call detected
    error Reentrancy();

    // ============================================================
    //                        STORAGE
    // ============================================================

    /// @dev Reentrancy guard slot - equals `uint72(bytes9(keccak256("_REENTRANCY_GUARD_SLOT")))`
    uint256 private constant _REENTRANCY_GUARD_SLOT = 0x929eee149b4bd21268;

    // ============================================================
    //                       MODIFIERS
    // ============================================================

    /// @notice Requires the contract to not be paused
    modifier whenNotPaused() {
        LibPausable._requireNotPaused();
        _;
    }

    /// @notice Requires the contract to be paused
    modifier whenPaused() {
        LibPausable._requirePaused();
        _;
    }

    /// @notice Prevents reentrant calls (Solady-style)
    modifier nonReentrant() {
        assembly ("memory-safe") {
            if eq(sload(_REENTRANCY_GUARD_SLOT), address()) {
                mstore(0x00, 0xab143c06) // `Reentrancy()`.
                revert(0x1c, 0x04)
            }
            sstore(_REENTRANCY_GUARD_SLOT, address())
        }
        _;
        assembly ("memory-safe") {
            sstore(_REENTRANCY_GUARD_SLOT, codesize())
        }
    }

    /// @notice Restricts access to accounts with the specified role
    modifier onlyRole(bytes32 role) {
        LibAccessControl._checkRole(role);
        _;
    }

    /// @notice Restricts access to the VRF coordinator
    modifier onlyVRFCoordinator() {
        AppStorage storage s = LibAppStorage.diamondStorage();
        if (msg.sender != s.vrfCoordinator) {
            revert LibErrors.NOT_VRF_COORDINATOR();
        }
        _;
    }
}
