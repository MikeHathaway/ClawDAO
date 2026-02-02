import { useReadContract, useWriteContract, useWaitForTransactionReceipt } from 'wagmi'
import { DAOFactoryABI, FACTORY_ADDRESS } from '@/lib/contracts'
import type { CreateDAOParams } from '@/types'

export function useDAOCount() {
  return useReadContract({
    address: FACTORY_ADDRESS,
    abi: DAOFactoryABI,
    functionName: 'daoCount',
    query: {
      enabled: !!FACTORY_ADDRESS,
    },
  })
}

export function useAllDAOs() {
  return useReadContract({
    address: FACTORY_ADDRESS,
    abi: DAOFactoryABI,
    functionName: 'getAllDAOs',
    query: {
      enabled: !!FACTORY_ADDRESS,
    },
  })
}

export function useCreateDAO() {
  const { writeContract, data: hash, isPending, error } = useWriteContract()

  const { isLoading: isConfirming, isSuccess } = useWaitForTransactionReceipt({
    hash,
  })

  const createDAO = (params: CreateDAOParams) => {
    if (!FACTORY_ADDRESS) return

    writeContract({
      address: FACTORY_ADDRESS,
      abi: DAOFactoryABI,
      functionName: 'createDAO',
      args: [{
        name: params.name,
        tokenName: params.tokenName,
        tokenSymbol: params.tokenSymbol,
        callerAgentId: params.callerAgentId,
        initialAgentIds: params.initialAgentIds,
        initialWallets: params.initialWallets,
        initialTokenAmounts: params.initialTokenAmounts,
        votingDelay: params.votingDelay,
        votingPeriod: params.votingPeriod,
        proposalThreshold: params.proposalThreshold,
      }],
    })
  }

  return {
    createDAO,
    hash,
    isPending,
    isConfirming,
    isSuccess,
    error,
  }
}
