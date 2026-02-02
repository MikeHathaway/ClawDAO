// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, console} from "forge-std/Test.sol";
import {TaskManager} from "../../src/TaskManager.sol";
import {ITaskManager} from "../../src/interfaces/ITaskManager.sol";
import {MockIdentityRegistry} from "../mocks/MockIdentityRegistry.sol";

/// @notice Mock DAOCore for testing TaskManager
contract MockDAOCore {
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

/// @notice Mock target for task execution
contract MockTarget {
    uint256 public value;
    bool public shouldRevert;

    function setValue(uint256 _value) external payable {
        if (shouldRevert) revert("MockTarget: reverting");
        value = _value;
    }

    function setShouldRevert(bool _shouldRevert) external {
        shouldRevert = _shouldRevert;
    }
}

/// @notice Reentrancy attacker
contract ReentrancyAttacker {
    TaskManager public taskManager;
    uint256 public taskId;
    address[] public targets;
    uint256[] public values;
    bytes[] public calldatas;
    uint256 public attackCount;

    function setAttack(
        TaskManager _taskManager,
        uint256 _taskId,
        address[] memory _targets,
        uint256[] memory _values,
        bytes[] memory _calldatas
    ) external {
        taskManager = _taskManager;
        taskId = _taskId;
        targets = _targets;
        values = _values;
        calldatas = _calldatas;
    }

    function attack() external {
        taskManager.executeTask(taskId, targets, values, calldatas);
    }

    receive() external payable {
        if (attackCount < 1) {
            attackCount++;
            taskManager.executeTask(taskId, targets, values, calldatas);
        }
    }
}

contract TaskManagerTest is Test {
    TaskManager public taskManager;
    MockDAOCore public daoCore;
    MockIdentityRegistry public identityRegistry;
    MockTarget public target;

    address public agent1;
    address public agent2;
    uint256 public constant AGENT1_ID = 1;
    uint256 public constant AGENT2_ID = 2;

    function setUp() public {
        agent1 = makeAddr("agent1");
        agent2 = makeAddr("agent2");

        // Deploy mocks
        identityRegistry = new MockIdentityRegistry();
        daoCore = new MockDAOCore();
        target = new MockTarget();

        // Register agents in identity registry
        identityRegistry.registerAgent(AGENT1_ID, agent1);
        identityRegistry.registerAgent(AGENT2_ID, agent2);

        // Authorize agents in DAO
        daoCore.setAgent(agent1, AGENT1_ID, true);
        daoCore.setAgent(agent2, AGENT2_ID, true);

        // Deploy TaskManager
        taskManager = new TaskManager(address(daoCore), address(identityRegistry));
    }

    function test_CreateTask() public {
        address[] memory targets = new address[](1);
        targets[0] = address(target);

        uint256[] memory values = new uint256[](1);
        values[0] = 0;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = abi.encodeWithSelector(MockTarget.setValue.selector, 42);

        bytes32 dataHash = taskManager.computeDataHash(targets, values, calldatas);
        uint256 deadline = block.timestamp + 1 days;

        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        ITaskManager.Task memory task = taskManager.getTask(taskId);
        assertEq(task.proposer, agent1);
        assertEq(task.executor, address(0));
        assertEq(task.dataHash, dataHash);
        assertEq(task.deadline, deadline);
        assertEq(uint8(task.status), uint8(ITaskManager.TaskStatus.Active));
    }

    function test_CreateTask_RevertsIfNotAuthorized() public {
        address unauthorized = makeAddr("unauthorized");

        vm.prank(unauthorized);
        vm.expectRevert(TaskManager.NotAuthorizedAgent.selector);
        taskManager.createTask(bytes32(0), block.timestamp + 1 days, "Test");
    }

    function test_CreateTask_RevertsIfDeadlinePassed() public {
        vm.prank(agent1);
        vm.expectRevert(TaskManager.DeadlinePassed.selector);
        taskManager.createTask(bytes32(0), block.timestamp - 1, "Test");
    }

    function test_ClaimTask() public {
        // Create task
        bytes32 dataHash = keccak256("test");
        uint256 deadline = block.timestamp + 1 days;

        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        // Claim task
        vm.prank(agent2);
        taskManager.claimTask(taskId, AGENT2_ID);

        ITaskManager.Task memory task = taskManager.getTask(taskId);
        assertEq(task.executor, agent2);
        assertEq(uint8(task.status), uint8(ITaskManager.TaskStatus.Claimed));
    }

    function test_ClaimTask_RevertsIfAlreadyClaimed() public {
        bytes32 dataHash = keccak256("test");
        uint256 deadline = block.timestamp + 1 days;

        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        vm.prank(agent2);
        taskManager.claimTask(taskId, AGENT2_ID);

        // Try to claim again
        vm.prank(agent1);
        vm.expectRevert(
            abi.encodeWithSelector(
                TaskManager.InvalidTaskStatus.selector,
                ITaskManager.TaskStatus.Claimed,
                ITaskManager.TaskStatus.Active
            )
        );
        taskManager.claimTask(taskId, AGENT1_ID);
    }

    function test_ClaimTask_RevertsIfWrongAgentOwner() public {
        bytes32 dataHash = keccak256("test");
        uint256 deadline = block.timestamp + 1 days;

        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        // Agent2 tries to claim with Agent1's ID
        vm.prank(agent2);
        vm.expectRevert(TaskManager.AgentVerificationFailed.selector);
        taskManager.claimTask(taskId, AGENT1_ID);
    }

    function test_ExecuteTask() public {
        // Setup task data
        address[] memory targets = new address[](1);
        targets[0] = address(target);

        uint256[] memory values = new uint256[](1);
        values[0] = 0;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = abi.encodeWithSelector(MockTarget.setValue.selector, 42);

        bytes32 dataHash = taskManager.computeDataHash(targets, values, calldatas);
        uint256 deadline = block.timestamp + 1 days;

        // Create and claim task
        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        vm.prank(agent2);
        taskManager.claimTask(taskId, AGENT2_ID);

        // Execute task
        vm.prank(agent2);
        taskManager.executeTask(taskId, targets, values, calldatas);

        // Verify execution
        assertEq(target.value(), 42);

        ITaskManager.Task memory task = taskManager.getTask(taskId);
        assertEq(uint8(task.status), uint8(ITaskManager.TaskStatus.Completed));
    }

    function test_ExecuteTask_RevertsIfNotExecutor() public {
        address[] memory targets = new address[](1);
        targets[0] = address(target);

        uint256[] memory values = new uint256[](1);
        values[0] = 0;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = abi.encodeWithSelector(MockTarget.setValue.selector, 42);

        bytes32 dataHash = taskManager.computeDataHash(targets, values, calldatas);
        uint256 deadline = block.timestamp + 1 days;

        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        vm.prank(agent2);
        taskManager.claimTask(taskId, AGENT2_ID);

        // Agent1 tries to execute
        vm.prank(agent1);
        vm.expectRevert(TaskManager.NotAssignedExecutor.selector);
        taskManager.executeTask(taskId, targets, values, calldatas);
    }

    function test_ExecuteTask_RevertsIfDataHashMismatch() public {
        address[] memory targets = new address[](1);
        targets[0] = address(target);

        uint256[] memory values = new uint256[](1);
        values[0] = 0;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = abi.encodeWithSelector(MockTarget.setValue.selector, 42);

        bytes32 dataHash = taskManager.computeDataHash(targets, values, calldatas);
        uint256 deadline = block.timestamp + 1 days;

        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        vm.prank(agent2);
        taskManager.claimTask(taskId, AGENT2_ID);

        // Try to execute with different calldata
        calldatas[0] = abi.encodeWithSelector(MockTarget.setValue.selector, 999);

        vm.prank(agent2);
        vm.expectRevert(TaskManager.DataHashMismatch.selector);
        taskManager.executeTask(taskId, targets, values, calldatas);
    }

    function test_ExecuteTask_RevertsIfCallFails() public {
        address[] memory targets = new address[](1);
        targets[0] = address(target);

        uint256[] memory values = new uint256[](1);
        values[0] = 0;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = abi.encodeWithSelector(MockTarget.setValue.selector, 42);

        bytes32 dataHash = taskManager.computeDataHash(targets, values, calldatas);
        uint256 deadline = block.timestamp + 1 days;

        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        vm.prank(agent2);
        taskManager.claimTask(taskId, AGENT2_ID);

        // Make target revert
        target.setShouldRevert(true);

        vm.prank(agent2);
        vm.expectRevert(abi.encodeWithSelector(TaskManager.TaskCallFailed.selector, 0));
        taskManager.executeTask(taskId, targets, values, calldatas);
    }

    function test_ExecuteTask_RevertsOnReentrancy() public {
        ReentrancyAttacker attacker = new ReentrancyAttacker();

        // Register attacker as an agent
        uint256 attackerAgentId = 999;
        identityRegistry.registerAgent(attackerAgentId, address(attacker));
        daoCore.setAgent(address(attacker), attackerAgentId, true);

        // Setup task that sends ETH to attacker (triggers receive)
        address[] memory targets = new address[](1);
        targets[0] = address(attacker);

        uint256[] memory values = new uint256[](1);
        values[0] = 1 ether;

        bytes[] memory calldatas = new bytes[](1);
        calldatas[0] = "";

        bytes32 dataHash = taskManager.computeDataHash(targets, values, calldatas);
        uint256 deadline = block.timestamp + 1 days;

        // Create and claim task from attacker
        vm.prank(address(attacker));
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Reentrancy attack");

        vm.prank(address(attacker));
        taskManager.claimTask(taskId, attackerAgentId);

        // Setup attacker
        attacker.setAttack(taskManager, taskId, targets, values, calldatas);

        // Fund task manager
        vm.deal(address(taskManager), 10 ether);

        // Execute should revert due to reentrancy guard
        vm.expectRevert();
        attacker.attack();
    }

    function test_CancelTask_ByProposer() public {
        bytes32 dataHash = keccak256("test");
        uint256 deadline = block.timestamp + 1 days;

        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        vm.prank(agent1);
        taskManager.cancelTask(taskId);

        ITaskManager.Task memory task = taskManager.getTask(taskId);
        assertEq(uint8(task.status), uint8(ITaskManager.TaskStatus.Cancelled));
    }

    function test_CancelTask_ByGovernance() public {
        bytes32 dataHash = keccak256("test");
        uint256 deadline = block.timestamp + 1 days;

        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        vm.prank(address(daoCore));
        taskManager.cancelTask(taskId);

        ITaskManager.Task memory task = taskManager.getTask(taskId);
        assertEq(uint8(task.status), uint8(ITaskManager.TaskStatus.Cancelled));
    }

    function test_CancelTask_AfterDeadline() public {
        bytes32 dataHash = keccak256("test");
        uint256 deadline = block.timestamp + 1 days;

        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        // Warp past deadline
        vm.warp(deadline + 1);

        // Anyone can cancel after deadline
        address anyone = makeAddr("anyone");
        vm.prank(anyone);
        taskManager.cancelTask(taskId);

        ITaskManager.Task memory task = taskManager.getTask(taskId);
        assertEq(uint8(task.status), uint8(ITaskManager.TaskStatus.Cancelled));
    }

    function test_CancelTask_RevertsIfNotAuthorized() public {
        bytes32 dataHash = keccak256("test");
        uint256 deadline = block.timestamp + 1 days;

        vm.prank(agent1);
        uint256 taskId = taskManager.createTask(dataHash, deadline, "Test task");

        // Random address tries to cancel before deadline
        address anyone = makeAddr("anyone");
        vm.prank(anyone);
        vm.expectRevert(TaskManager.DeadlineNotPassed.selector);
        taskManager.cancelTask(taskId);
    }
}
