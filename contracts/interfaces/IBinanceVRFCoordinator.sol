// SPDX-License-Identifier: MIT
pragma solidity 0.8.33;

/**
 * @title IBinanceVRFCoordinator
 * @notice Interface for Binance Oracle VRF Coordinator
 * @dev https://oracle.binance.com/docs/vrf/overview/
 */
interface IBinanceVRFCoordinator {
    /**
     * @notice Get VRF configuration
     * @return minimumRequestConfirmations Minimum confirmations
     * @return maxGasLimit Maximum callback gas limit
     * @return keyHashes Registered key hashes
     */
    function getRequestConfig()
        external
        view
        returns (uint16, uint32, bytes32[] memory);

    /**
     * @notice Request random words
     * @param keyHash Key hash for the oracle
     * @param subId Subscription ID
     * @param minimumRequestConfirmations Minimum block confirmations
     * @param callbackGasLimit Gas limit for callback
     * @param numWords Number of random words to request
     * @return requestId Unique request identifier
     */
    function requestRandomWords(
        bytes32 keyHash,
        uint64 subId,
        uint16 minimumRequestConfirmations,
        uint32 callbackGasLimit,
        uint32 numWords
    ) external returns (uint256 requestId);

    /**
     * @notice Create a new subscription
     * @return subId New subscription ID
     */
    function createSubscription() external returns (uint64 subId);

    /**
     * @notice Get subscription details
     * @param subId Subscription ID
     * @return balance BNB balance (in wei)
     * @return reqCount Number of requests made
     * @return owner Subscription owner
     * @return consumers List of consumer addresses
     */
    function getSubscription(
        uint64 subId
    )
        external
        view
        returns (
            uint96 balance,
            uint64 reqCount,
            address owner,
            address[] memory consumers
        );

    /**
     * @notice Add a consumer to the subscription
     * @param subId Subscription ID
     * @param consumer Consumer contract address
     */
    function addConsumer(uint64 subId, address consumer) external;

    /**
     * @notice Remove a consumer from the subscription
     * @param subId Subscription ID
     * @param consumer Consumer contract address
     */
    function removeConsumer(uint64 subId, address consumer) external;

    /**
     * @notice Cancel subscription and send remaining balance
     * @param subId Subscription ID
     * @param to Address to receive remaining balance
     */
    function cancelSubscription(uint64 subId, address to) external;

    /**
     * @notice Check if subscription has pending requests
     * @param subId Subscription ID
     * @return True if pending requests exist
     */
    function pendingRequestExists(uint64 subId) external view returns (bool);

    /**
     * @notice Deposit BNB to subscription
     * @param subId Subscription ID
     * @dev Send BNB as msg.value
     */
    function deposit(uint64 subId) external payable;
}
