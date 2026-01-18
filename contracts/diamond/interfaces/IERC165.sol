// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

/**
 * @title IERC165
 * @notice Standard interface detection per ERC-165
 */
interface IERC165 {
    function supportsInterface(bytes4 interfaceId) external view returns (bool);
}
