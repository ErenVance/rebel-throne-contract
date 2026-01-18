// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

import {LibErrors} from "./LibErrors.sol";

/**
 * @title LibAccessControl
 * @notice Access control module with isolated diamond storage
 * @dev Based on OpenZeppelin AccessControl, using a dedicated storage slot
 */
library LibAccessControl {
    // ============================================================
    //                        STORAGE
    // ============================================================

    /// @notice Storage slot location
    bytes32 internal constant STORAGE_SLOT =
        keccak256("rebelthrone.accesscontrol.storage");

    /// @notice Default admin role identifier
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;

    /// @notice Admin role identifier
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    /// @notice Upgrader role identifier
    bytes32 public constant UPGRADER_ROLE = keccak256("UPGRADER_ROLE");

    struct AccessControlStorage {
        mapping(bytes32 => mapping(address => bool)) roles;
    }

    // ============================================================
    //                         EVENTS
    // ============================================================

    /// @notice Emitted when a role is granted
    event RoleGranted(
        bytes32 indexed role,
        address indexed account,
        address indexed sender
    );

    /// @notice Emitted when a role is revoked
    event RoleRevoked(
        bytes32 indexed role,
        address indexed account,
        address indexed sender
    );

    // ============================================================
    //                     STORAGE ACCESS
    // ============================================================

    function _storage() private pure returns (AccessControlStorage storage s) {
        bytes32 slot = STORAGE_SLOT;
        assembly {
            s.slot := slot
        }
    }

    // ============================================================
    //                         QUERIES
    // ============================================================

    /// @notice Checks if an account has a role
    function hasRole(
        bytes32 role,
        address account
    ) internal view returns (bool) {
        return _storage().roles[role][account];
    }

    // ============================================================
    //                       VALIDATION
    // ============================================================

    /// @notice Reverts if caller lacks the role
    function _checkRole(bytes32 role) internal view {
        if (!hasRole(role, msg.sender)) {
            revert LibErrors.MISSING_ROLE(role);
        }
    }

    /// @notice Reverts if account lacks the role
    function _checkRole(bytes32 role, address account) internal view {
        if (!hasRole(role, account)) {
            revert LibErrors.MISSING_ROLE(role);
        }
    }

    // ============================================================
    //                     STATE CHANGES
    // ============================================================

    /// @notice Grants a role to an account
    function _grantRole(bytes32 role, address account) internal returns (bool) {
        AccessControlStorage storage s = _storage();
        if (!s.roles[role][account]) {
            s.roles[role][account] = true;
            emit RoleGranted(role, account, msg.sender);
            return true;
        }
        return false;
    }

    /// @notice Revokes a role from an account
    function _revokeRole(bytes32 role, address account) internal returns (bool) {
        AccessControlStorage storage s = _storage();
        if (s.roles[role][account]) {
            s.roles[role][account] = false;
            emit RoleRevoked(role, account, msg.sender);
            return true;
        }
        return false;
    }

    /// @notice Directly sets a role (for initialization)
    function _setRole(bytes32 role, address account, bool granted) internal {
        _storage().roles[role][account] = granted;
    }
}
