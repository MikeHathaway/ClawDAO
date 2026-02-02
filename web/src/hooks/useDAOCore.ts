import { useReadContract, useReadContracts, useWriteContract, useWaitForTransactionReceipt } from 'wagmi'
import { DAOCoreABI } from '@/lib/contracts'
import { encodeFunctionData } from 'viem'

export function useDAOName(address: `0x${string}` | undefined) {
  return useReadContract({
    address,
    abi: DAOCoreABI,
    functionName: 'name',
    query: {
      enabled: !!address,
    },
  })
}

export function useDAOInfo(address: `0x${string}` | undefined) {
  return useReadContracts({
    contracts: [
      { address, abi: DAOCoreABI, functionName: 'name' },
      { address, abi: DAOCoreABI, functionName: 'governanceToken' },
      { address, abi: DAOCoreABI, functionName: 'taskManager' },
      { address, abi: DAOCoreABI, functionName: 'identityRegistry' },
      { address, abi: DAOCoreABI, functionName: 'reputationRegistry' },
      { address, abi: DAOCoreABI, functionName: 'votingDelay' },
      { address, abi: DAOCoreABI, functionName: 'votingPeriod' },
      { address, abi: DAOCoreABI, functionName: 'proposalThreshold' },
    ],
    query: {
      enabled: !!address,
    },
  })
}

export function useIsAuthorizedAgent(daoAddress: `0x${string}` | undefined, agentId: bigint | undefined) {
  return useReadContract({
    address: daoAddress,
    abi: DAOCoreABI,
    functionName: 'isAuthorizedAgent',
    args: agentId !== undefined ? [agentId] : undefined,
    query: {
      enabled: !!daoAddress && agentId !== undefined,
    },
  })
}

export function useAgentId(daoAddress: `0x${string}` | undefined, wallet: `0x${string}` | undefined) {
  return useReadContract({
    address: daoAddress,
    abi: DAOCoreABI,
    functionName: 'getAgentId',
    args: wallet ? [wallet] : undefined,
    query: {
      enabled: !!daoAddress && !!wallet,
    },
  })
}

export function usePropose() {
  const { writeContract, data: hash, isPending, error } = useWriteContract()

  const { isLoading: isConfirming, isSuccess } = useWaitForTransactionReceipt({
    hash,
  })

  const propose = (
    daoAddress: `0x${string}`,
    targets: `0x${string}`[],
    values: bigint[],
    calldatas: `0x${string}`[],
    description: string
  ) => {
    writeContract({
      address: daoAddress,
      abi: DAOCoreABI,
      functionName: 'propose',
      args: [targets, values, calldatas, description],
    })
  }

  return { propose, hash, isPending, isConfirming, isSuccess, error }
}

export function useCastVote() {
  const { writeContract, data: hash, isPending, error } = useWriteContract()

  const { isLoading: isConfirming, isSuccess } = useWaitForTransactionReceipt({
    hash,
  })

  const castVote = (daoAddress: `0x${string}`, proposalId: bigint, support: number) => {
    writeContract({
      address: daoAddress,
      abi: DAOCoreABI,
      functionName: 'castVote',
      args: [proposalId, support],
    })
  }

  return { castVote, hash, isPending, isConfirming, isSuccess, error }
}

export function useExecute() {
  const { writeContract, data: hash, isPending, error } = useWriteContract()

  const { isLoading: isConfirming, isSuccess } = useWaitForTransactionReceipt({
    hash,
  })

  const execute = (
    daoAddress: `0x${string}`,
    targets: `0x${string}`[],
    values: bigint[],
    calldatas: `0x${string}`[],
    descriptionHash: `0x${string}`
  ) => {
    writeContract({
      address: daoAddress,
      abi: DAOCoreABI,
      functionName: 'execute',
      args: [targets, values, calldatas, descriptionHash],
    })
  }

  return { execute, hash, isPending, isConfirming, isSuccess, error }
}

// Helper to encode authorize agent calldata
export function encodeAuthorizeAgent(agentId: bigint, wallet: `0x${string}`): `0x${string}` {
  return encodeFunctionData({
    abi: DAOCoreABI,
    functionName: 'authorizeAgent',
    args: [agentId, wallet],
  })
}

// Helper to encode mint calldata
export function encodeExecuteMint(recipients: `0x${string}`[], amounts: bigint[]): `0x${string}` {
  return encodeFunctionData({
    abi: DAOCoreABI,
    functionName: 'executeMint',
    args: [recipients, amounts],
  })
}
