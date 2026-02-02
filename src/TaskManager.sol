// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {ITaskManager} from "./interfaces/ITaskManager.sol";
import {IERC8004Identity} from "./interfaces/IERC8004Identity.sol";

/// @title TaskManager
/// @notice Coordinates task creation, claiming, and execution for DAO agents
/// @dev Owned by DAOCore, only authorized agents can create/claim tasks
contract TaskManager is ITaskManager, ReentrancyGuard {
    /// @notice The DAOCore contract that owns this TaskManager
    address public immutable daoCore;

    /// @notice The ERC-8004 Identity Registry for agent verification
    IERC8004Identity public immutable identityRegistry;

    /// @notice Mapping of task ID to task data
    mapping(uint256 => Task) private _tasks;

    /// @notice The next task ID to be assigned
    uint256 public nextTaskId;

    /// @notice Error thrown when caller is not an authorized agent
    error NotAuthorizedAgent();

    /// @notice Error thrown when caller is not the DAOCore
    error NotDAOCore();

    /// @notice Error thrown when task does not exist
    error TaskNotFound();

    /// @notice Error thrown when task is not in expected status
    error InvalidTaskStatus(TaskStatus current, TaskStatus expected);

    /// @notice Error thrown when task deadline has passed
    error DeadlinePassed();

    /// @notice Error thrown when task deadline has not passed (for cancellation)
    error DeadlineNotPassed();

    /// @notice Error thrown when caller is not the assigned executor
    error NotAssignedExecutor();

    /// @notice Error thrown when data hash doesn't match
    error DataHashMismatch();

    /// @notice Error thrown when a task call fails
    error TaskCallFailed(uint256 index);

    /// @notice Error thrown when array lengths don't match
    error ArrayLengthMismatch();

    /// @notice Error thrown when agent verification fails
    error AgentVerificationFailed();

    modifier onlyDAOCore() {
        if (msg.sender != daoCore) revert NotDAOCore();
        _;
    }

    modifier onlyAuthorizedAgent() {
        if (!_isAuthorizedAgent(msg.sender)) revert NotAuthorizedAgent();
        _;
    }

    /// @param daoCore_ The DAOCore contract address
    /// @param identityRegistry_ The ERC-8004 Identity Registry address
    constructor(address daoCore_, address identityRegistry_) {
        daoCore = daoCore_;
        identityRegistry = IERC8004Identity(identityRegistry_);
    }

    /// @inheritdoc ITaskManager
    function createTask(
        bytes32 dataHash,
        uint256 deadline,
        string calldata description
    ) external onlyAuthorizedAgent returns (uint256 taskId) {
        if (deadline <= block.timestamp) revert DeadlinePassed();

        taskId = nextTaskId++;
        _tasks[taskId] = Task({
            proposer: msg.sender,
            executor: address(0),
            dataHash: dataHash,
            deadline: deadline,
            status: TaskStatus.Active
        });

        emit TaskCreated(taskId, msg.sender, dataHash, deadline, description);
    }

    /// @inheritdoc ITaskManager
    function claimTask(uint256 taskId, uint256 agentId) external {
        Task storage task = _tasks[taskId];

        if (task.proposer == address(0)) revert TaskNotFound();
        if (task.status != TaskStatus.Active) {
            revert InvalidTaskStatus(task.status, TaskStatus.Active);
        }
        if (block.timestamp > task.deadline) revert DeadlinePassed();

        // Verify the caller owns the agent ID
        if (!identityRegistry.exists(agentId)) revert AgentVerificationFailed();
        if (identityRegistry.ownerOf(agentId) != msg.sender) revert AgentVerificationFailed();

        // Verify the agent is authorized in the DAO
        if (!_isAuthorizedAgent(msg.sender)) revert NotAuthorizedAgent();

        task.executor = msg.sender;
        task.status = TaskStatus.Claimed;

        emit TaskClaimed(taskId, msg.sender, agentId);
    }

    /// @inheritdoc ITaskManager
    function executeTask(
        uint256 taskId,
        address[] calldata targets,
        uint256[] calldata values,
        bytes[] calldata calldatas
    ) external payable nonReentrant {
        if (targets.length != values.length || values.length != calldatas.length) {
            revert ArrayLengthMismatch();
        }

        Task storage task = _tasks[taskId];

        if (task.proposer == address(0)) revert TaskNotFound();
        if (task.status != TaskStatus.Claimed) {
            revert InvalidTaskStatus(task.status, TaskStatus.Claimed);
        }
        if (task.executor != msg.sender) revert NotAssignedExecutor();
        if (block.timestamp > task.deadline) revert DeadlinePassed();

        // Verify the data hash matches
        bytes32 computedHash = keccak256(abi.encode(targets, values, calldatas));
        if (computedHash != task.dataHash) revert DataHashMismatch();

        // Execute all calls
        for (uint256 i = 0; i < targets.length; i++) {
            (bool success,) = targets[i].call{value: values[i]}(calldatas[i]);
            if (!success) revert TaskCallFailed(i);
        }

        task.status = TaskStatus.Completed;

        emit TaskCompleted(taskId, msg.sender);
    }

    /// @inheritdoc ITaskManager
    function cancelTask(uint256 taskId) external {
        Task storage task = _tasks[taskId];

        if (task.proposer == address(0)) revert TaskNotFound();
        if (task.status == TaskStatus.Completed || task.status == TaskStatus.Cancelled) {
            revert InvalidTaskStatus(task.status, TaskStatus.Active);
        }

        // Can cancel if:
        // 1. Caller is the proposer (can cancel anytime before completion)
        // 2. Caller is DAOCore (governance can cancel any task)
        // 3. Deadline has passed and task is uncompleted
        bool isProposer = msg.sender == task.proposer;
        bool isGovernance = msg.sender == daoCore;
        bool isExpired = block.timestamp > task.deadline;

        if (!isProposer && !isGovernance && !isExpired) {
            revert DeadlineNotPassed();
        }

        task.status = TaskStatus.Cancelled;

        emit TaskCancelled(taskId, msg.sender);
    }

    /// @inheritdoc ITaskManager
    function getTask(uint256 taskId) external view returns (Task memory) {
        return _tasks[taskId];
    }

    /// @notice Compute the data hash for task execution
    /// @param targets Target addresses
    /// @param values ETH values
    /// @param calldatas Call data
    /// @return The keccak256 hash of the encoded parameters
    function computeDataHash(
        address[] calldata targets,
        uint256[] calldata values,
        bytes[] calldata calldatas
    ) external pure returns (bytes32) {
        return keccak256(abi.encode(targets, values, calldatas));
    }

    /// @notice Check if a wallet belongs to an authorized agent
    /// @param wallet The wallet to check
    /// @return True if the wallet belongs to an authorized agent
    function _isAuthorizedAgent(address wallet) internal view returns (bool) {
        // Query DAOCore to check if the wallet belongs to an authorized agent
        (bool success, bytes memory data) = daoCore.staticcall(
            abi.encodeWithSignature("getAgentId(address)", wallet)
        );
        if (!success) return false;

        uint256 agentId = abi.decode(data, (uint256));
        if (agentId == 0) return false;

        (success, data) = daoCore.staticcall(
            abi.encodeWithSignature("isAuthorizedAgent(uint256)", agentId)
        );
        if (!success) return false;

        return abi.decode(data, (bool));
    }

    /// @notice Receive ETH for task execution
    receive() external payable {}
}
