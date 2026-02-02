// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title ITaskManager
/// @notice Interface for the task coordination contract
interface ITaskManager {
    /// @notice Task status enumeration
    enum TaskStatus {
        Active,
        Claimed,
        Completed,
        Cancelled
    }

    /// @notice Task data structure
    struct Task {
        address proposer;
        address executor;
        bytes32 dataHash;
        uint256 deadline;
        TaskStatus status;
    }

    /// @notice Emitted when a new task is created
    event TaskCreated(uint256 indexed taskId, address indexed proposer, bytes32 dataHash, uint256 deadline, string description);

    /// @notice Emitted when a task is claimed by an agent
    event TaskClaimed(uint256 indexed taskId, address indexed executor, uint256 agentId);

    /// @notice Emitted when a task is completed
    event TaskCompleted(uint256 indexed taskId, address indexed executor);

    /// @notice Emitted when a task is cancelled
    event TaskCancelled(uint256 indexed taskId, address indexed canceller);

    /// @notice Create a new task
    /// @param dataHash Hash of (targets, values, calldatas)
    /// @param deadline Unix timestamp by which task must be completed
    /// @param description Human-readable task description
    /// @return taskId The ID of the created task
    function createTask(bytes32 dataHash, uint256 deadline, string calldata description) external returns (uint256 taskId);

    /// @notice Claim a task for execution
    /// @param taskId The task to claim
    /// @param agentId The claiming agent's ERC-8004 ID
    function claimTask(uint256 taskId, uint256 agentId) external;

    /// @notice Execute a claimed task
    /// @param taskId The task to execute
    /// @param targets Target addresses for calls
    /// @param values ETH values for calls
    /// @param calldatas Calldata for each call
    function executeTask(
        uint256 taskId,
        address[] calldata targets,
        uint256[] calldata values,
        bytes[] calldata calldatas
    ) external payable;

    /// @notice Cancel an expired or unclaimed task
    /// @param taskId The task to cancel
    function cancelTask(uint256 taskId) external;

    /// @notice Get task details
    /// @param taskId The task ID
    /// @return The task struct
    function getTask(uint256 taskId) external view returns (Task memory);

    /// @notice Get the next task ID that will be assigned
    /// @return The next task ID
    function nextTaskId() external view returns (uint256);
}
