import { useReadContract, useWriteContract, useWaitForTransactionReceipt } from 'wagmi'
import { TaskManagerABI } from '@/lib/contracts'
import { encodeAbiParameters, keccak256 } from 'viem'

export function useTask(taskManagerAddress: `0x${string}` | undefined, taskId: bigint | undefined) {
  return useReadContract({
    address: taskManagerAddress,
    abi: TaskManagerABI,
    functionName: 'getTask',
    args: taskId !== undefined ? [taskId] : undefined,
    query: {
      enabled: !!taskManagerAddress && taskId !== undefined,
    },
  })
}

export function useNextTaskId(taskManagerAddress: `0x${string}` | undefined) {
  return useReadContract({
    address: taskManagerAddress,
    abi: TaskManagerABI,
    functionName: 'nextTaskId',
    query: {
      enabled: !!taskManagerAddress,
    },
  })
}

export function useCreateTask() {
  const { writeContract, data: hash, isPending, error } = useWriteContract()

  const { isLoading: isConfirming, isSuccess } = useWaitForTransactionReceipt({
    hash,
  })

  const createTask = (
    taskManagerAddress: `0x${string}`,
    dataHash: `0x${string}`,
    deadline: bigint,
    description: string
  ) => {
    writeContract({
      address: taskManagerAddress,
      abi: TaskManagerABI,
      functionName: 'createTask',
      args: [dataHash, deadline, description],
    })
  }

  return { createTask, hash, isPending, isConfirming, isSuccess, error }
}

export function useClaimTask() {
  const { writeContract, data: hash, isPending, error } = useWriteContract()

  const { isLoading: isConfirming, isSuccess } = useWaitForTransactionReceipt({
    hash,
  })

  const claimTask = (
    taskManagerAddress: `0x${string}`,
    taskId: bigint,
    agentId: bigint
  ) => {
    writeContract({
      address: taskManagerAddress,
      abi: TaskManagerABI,
      functionName: 'claimTask',
      args: [taskId, agentId],
    })
  }

  return { claimTask, hash, isPending, isConfirming, isSuccess, error }
}

export function useExecuteTask() {
  const { writeContract, data: hash, isPending, error } = useWriteContract()

  const { isLoading: isConfirming, isSuccess } = useWaitForTransactionReceipt({
    hash,
  })

  const executeTask = (
    taskManagerAddress: `0x${string}`,
    taskId: bigint,
    targets: `0x${string}`[],
    values: bigint[],
    calldatas: `0x${string}`[]
  ) => {
    writeContract({
      address: taskManagerAddress,
      abi: TaskManagerABI,
      functionName: 'executeTask',
      args: [taskId, targets, values, calldatas],
    })
  }

  return { executeTask, hash, isPending, isConfirming, isSuccess, error }
}

export function useCancelTask() {
  const { writeContract, data: hash, isPending, error } = useWriteContract()

  const { isLoading: isConfirming, isSuccess } = useWaitForTransactionReceipt({
    hash,
  })

  const cancelTask = (taskManagerAddress: `0x${string}`, taskId: bigint) => {
    writeContract({
      address: taskManagerAddress,
      abi: TaskManagerABI,
      functionName: 'cancelTask',
      args: [taskId],
    })
  }

  return { cancelTask, hash, isPending, isConfirming, isSuccess, error }
}

// Helper to compute task data hash
export function computeTaskDataHash(
  targets: `0x${string}`[],
  values: bigint[],
  calldatas: `0x${string}`[]
): `0x${string}` {
  const encoded = encodeAbiParameters(
    [
      { type: 'address[]' },
      { type: 'uint256[]' },
      { type: 'bytes[]' },
    ],
    [targets, values, calldatas]
  )
  return keccak256(encoded)
}
