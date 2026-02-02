// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {TaskManager} from "../../../src/TaskManager.sol";
import {ITaskManager} from "../../../src/interfaces/ITaskManager.sol";
import {MockIdentityRegistry} from "../../mocks/MockIdentityRegistry.sol";

/// @title MockDAOCoreForHandler
/// @notice Minimal mock for TaskManager authorization checks
contract MockDAOCoreForHandler {
    mapping(address => uint256) public walletToAgentId;
    mapping(uint256 => bool) public authorizedAgents;

    function setAgent(address wallet, uint256 agentId, bool authorized) external {
        walletToAgentId[wallet] = agentId;
        authorizedAgents[agentId] = authorized;
    }

    function getAgentId(address wallet) external view returns (uint256) {
        return walletToAgentId[wallet];
    }

    function isAuthorizedAgent(uint256 agentId) external view returns (bool) {
        return authorizedAgents[agentId];
    }
}

/// @title TaskManagerHandler
/// @notice Handler contract for TaskManager invariant testing
contract TaskManagerHandler is Test {
    TaskManager public taskManager;
    MockDAOCoreForHandler public daoCore;
    MockIdentityRegistry public identityRegistry;

    // Ghost variables
    uint256 public ghost_tasksCreated;
    uint256 public ghost_tasksClaimed;
    uint256 public ghost_tasksCompleted;
    uint256 public ghost_tasksCancelled;
    uint256 public ghost_previousNextTaskId;

    // Track task status history for invariant checking
    mapping(uint256 => ITaskManager.TaskStatus[]) public taskStatusHistory;

    // Agents
    address[] public agents;
    mapping(address => uint256) public agentIds;
    uint256 public nextAgentId = 1;

    // Tasks created
    uint256[] public createdTaskIds;
    mapping(uint256 => bytes32) public taskDataHashes;
    mapping(uint256 => address[]) public taskTargets;
    mapping(uint256 => uint256[]) public taskValues;
    mapping(uint256 => bytes[]) public taskCalldatas;

    constructor() {
        daoCore = new MockDAOCoreForHandler();
        identityRegistry = new MockIdentityRegistry();
        taskManager = new TaskManager(address(daoCore), address(identityRegistry));

        ghost_previousNextTaskId = taskManager.nextTaskId();

        // Create initial agents
        for (uint256 i = 0; i < 5; i++) {
            _createAgent();
        }
    }

    function _createAgent() internal returns (address agent, uint256 agentId) {
        agentId = nextAgentId++;
        agent = makeAddr(string(abi.encodePacked("agent", agentId)));

        identityRegistry.registerAgent(agentId, agent);
        daoCore.setAgent(agent, agentId, true);

        agents.push(agent);
        agentIds[agent] = agentId;
    }

    /// @notice Create a task
    function createTask(uint256 agentSeed, uint256 deadlineOffset) external {
        if (agents.length == 0) return;

        address agent = agents[agentSeed % agents.length];
        uint256 deadline = block.timestamp + bound(deadlineOffset, 1 hours, 30 days);

        // Create simple task data
        address[] memory targets = new address[](1);
        targets[0] = address(0xdead);

        uint256[] memory values = new uint256[](1);
        values[0] = 0;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = abi.encodeWithSignature("doSomething()");

        bytes32 dataHash = taskManager.computeDataHash(targets, values, calldatas);

        vm.prank(agent);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        // Store for later use
        createdTaskIds.push(taskId);
        taskDataHashes[taskId] = dataHash;
        taskTargets[taskId] = targets;
        taskValues[taskId] = values;
        taskCalldatas[taskId] = calldatas;

        taskStatusHistory[taskId].push(ITaskManager.TaskStatus.Active);
        ghost_tasksCreated++;
    }

    /// @notice Claim a task
    function claimTask(uint256 taskSeed, uint256 agentSeed) external {
        if (createdTaskIds.length == 0 || agents.length == 0) return;

        uint256 taskId = createdTaskIds[taskSeed % createdTaskIds.length];
        address agent = agents[agentSeed % agents.length];
        uint256 agentId = agentIds[agent];

        ITaskManager.Task memory task = taskManager.getTask(taskId);

        // Only claim active tasks
        if (task.status != ITaskManager.TaskStatus.Active) return;
        if (block.timestamp > task.deadline) return;

        vm.prank(agent);
        try taskManager.claimTask(taskId, agentId) {
            taskStatusHistory[taskId].push(ITaskManager.TaskStatus.Claimed);
            ghost_tasksClaimed++;
        } catch {}
    }

    /// @notice Cancel a task
    function cancelTask(uint256 taskSeed) external {
        if (createdTaskIds.length == 0) return;

        uint256 taskId = createdTaskIds[taskSeed % createdTaskIds.length];
        ITaskManager.Task memory task = taskManager.getTask(taskId);

        // Can't cancel completed or already cancelled
        if (task.status == ITaskManager.TaskStatus.Completed ||
            task.status == ITaskManager.TaskStatus.Cancelled) return;

        // Cancel as proposer
        vm.prank(task.proposer);
        try taskManager.cancelTask(taskId) {
            taskStatusHistory[taskId].push(ITaskManager.TaskStatus.Cancelled);
            ghost_tasksCancelled++;
        } catch {}
    }

    /// @notice Warp time forward
    function warpTime(uint256 amount) external {
        amount = bound(amount, 0, 7 days);
        vm.warp(block.timestamp + amount);
    }

    /// @notice Roll block forward
    function rollBlock(uint256 amount) external {
        amount = bound(amount, 0, 1000);
        vm.roll(block.number + amount);
    }

    // View functions for invariant checking
    function getCreatedTaskCount() external view returns (uint256) {
        return createdTaskIds.length;
    }

    function getAgentCount() external view returns (uint256) {
        return agents.length;
    }

    function getTaskStatusHistoryLength(uint256 taskId) external view returns (uint256) {
        return taskStatusHistory[taskId].length;
    }

    function getTaskStatusHistory(uint256 taskId, uint256 index) external view returns (ITaskManager.TaskStatus) {
        return taskStatusHistory[taskId][index];
    }
}
