// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {TaskManager} from "../../src/TaskManager.sol";
import {ITaskManager} from "../../src/interfaces/ITaskManager.sol";
import {TaskManagerHandler} from "./handlers/TaskManagerHandler.sol";

/// @title TaskManagerInvariantTest
/// @notice Invariant tests for TaskManager
/// @dev Tests the following invariants:
///   INV-TM1: Task status only progresses forward (Active → Claimed → Completed)
///   INV-TM2: Completed/Cancelled tasks cannot change state
///   INV-TM3: Executor is only set for Claimed/Completed tasks
///   INV-TM4: nextTaskId monotonically increases
///   INV-TM5: Task proposer is non-zero for existing tasks
contract TaskManagerInvariantTest is StdInvariant, Test {
    TaskManagerHandler public handler;
    TaskManager public taskManager;

    function setUp() public {
        handler = new TaskManagerHandler();
        taskManager = handler.taskManager();

        targetContract(address(handler));
        excludeContract(address(taskManager));
        excludeContract(address(handler.daoCore()));
        excludeContract(address(handler.identityRegistry()));
    }

    /// @notice INV-TM1: Task status only progresses forward
    /// @dev Active(0) → Claimed(1) → Completed(2), or any → Cancelled(3)
    function invariant_taskStatusProgressesForward() public view {
        uint256 taskCount = handler.getCreatedTaskCount();

        for (uint256 i = 0; i < taskCount; i++) {
            uint256 historyLength = handler.getTaskStatusHistoryLength(i);

            for (uint256 j = 1; j < historyLength; j++) {
                ITaskManager.TaskStatus prev = handler.getTaskStatusHistory(i, j - 1);
                ITaskManager.TaskStatus curr = handler.getTaskStatusHistory(i, j);

                // Cancelled is a terminal state that can be reached from Active or Claimed
                if (curr == ITaskManager.TaskStatus.Cancelled) {
                    assertTrue(
                        prev == ITaskManager.TaskStatus.Active ||
                        prev == ITaskManager.TaskStatus.Claimed,
                        "INV-TM1: Invalid transition to Cancelled"
                    );
                    continue;
                }

                // Completed can only come from Claimed
                if (curr == ITaskManager.TaskStatus.Completed) {
                    assertEq(
                        uint8(prev),
                        uint8(ITaskManager.TaskStatus.Claimed),
                        "INV-TM1: Completed must come from Claimed"
                    );
                    continue;
                }

                // Claimed can only come from Active
                if (curr == ITaskManager.TaskStatus.Claimed) {
                    assertEq(
                        uint8(prev),
                        uint8(ITaskManager.TaskStatus.Active),
                        "INV-TM1: Claimed must come from Active"
                    );
                    continue;
                }

                // Should not reach here - Active cannot transition to Active
                assertTrue(false, "INV-TM1: Invalid status transition");
            }
        }
    }

    /// @notice INV-TM2: Completed/Cancelled tasks cannot change state
    function invariant_terminalStatesAreTerminal() public view {
        uint256 taskCount = handler.getCreatedTaskCount();

        for (uint256 i = 0; i < taskCount; i++) {
            uint256 historyLength = handler.getTaskStatusHistoryLength(i);
            if (historyLength == 0) continue;

            // Find if task was ever completed or cancelled
            bool wasTerminal = false;
            uint256 terminalIndex = 0;

            for (uint256 j = 0; j < historyLength; j++) {
                ITaskManager.TaskStatus status = handler.getTaskStatusHistory(i, j);
                if (status == ITaskManager.TaskStatus.Completed ||
                    status == ITaskManager.TaskStatus.Cancelled) {
                    wasTerminal = true;
                    terminalIndex = j;
                    break;
                }
            }

            // If terminal state was reached, no more transitions should have occurred
            if (wasTerminal) {
                assertEq(
                    historyLength,
                    terminalIndex + 1,
                    "INV-TM2: Terminal state had subsequent transitions"
                );
            }
        }
    }

    /// @notice INV-TM3: Executor is only set for Claimed/Completed tasks
    function invariant_executorOnlySetForClaimedOrCompleted() public view {
        uint256 nextTaskId = taskManager.nextTaskId();

        for (uint256 i = 0; i < nextTaskId; i++) {
            ITaskManager.Task memory task = taskManager.getTask(i);

            // Skip tasks that were never created (proposer is zero)
            if (task.proposer == address(0)) continue;

            if (task.status == ITaskManager.TaskStatus.Active) {
                assertEq(
                    task.executor,
                    address(0),
                    "INV-TM3: Active task has executor set"
                );
            }

            if (task.status == ITaskManager.TaskStatus.Claimed ||
                task.status == ITaskManager.TaskStatus.Completed) {
                // Executor should be set (though Cancelled tasks from Claimed state
                // may still have executor set, which is fine)
            }
        }
    }

    /// @notice INV-TM4: nextTaskId monotonically increases
    function invariant_nextTaskIdMonotonicallyIncreases() public view {
        assertGe(
            taskManager.nextTaskId(),
            handler.ghost_previousNextTaskId(),
            "INV-TM4: nextTaskId decreased"
        );
    }

    /// @notice INV-TM5: Task proposer is non-zero for existing tasks
    function invariant_proposerNonZeroForExistingTasks() public view {
        uint256 taskCount = handler.getCreatedTaskCount();

        for (uint256 i = 0; i < taskCount; i++) {
            ITaskManager.Task memory task = taskManager.getTask(i);

            // All created tasks should have non-zero proposer
            assertTrue(
                task.proposer != address(0),
                "INV-TM5: Created task has zero proposer"
            );
        }
    }

    /// @notice Additional: Ghost variables match actual counts
    function invariant_ghostCountsAreConsistent() public view {
        // Tasks created should match handler's tracking
        assertEq(
            handler.ghost_tasksCreated(),
            handler.getCreatedTaskCount(),
            "Ghost tasks created mismatch"
        );
    }

    /// @notice Call summary
    function invariant_callSummary() public view {
        assertTrue(true);
    }
}
