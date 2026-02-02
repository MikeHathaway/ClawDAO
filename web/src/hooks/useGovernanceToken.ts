import { useReadContract, useWriteContract, useWaitForTransactionReceipt } from 'wagmi'
import { GovernanceTokenABI } from '@/lib/contracts'

export function useTokenBalance(tokenAddress: `0x${string}` | undefined, account: `0x${string}` | undefined) {
  return useReadContract({
    address: tokenAddress,
    abi: GovernanceTokenABI,
    functionName: 'balanceOf',
    args: account ? [account] : undefined,
    query: {
      enabled: !!tokenAddress && !!account,
    },
  })
}

export function useTokenInfo(tokenAddress: `0x${string}` | undefined) {
  return useReadContract({
    address: tokenAddress,
    abi: GovernanceTokenABI,
    functionName: 'name',
    query: {
      enabled: !!tokenAddress,
    },
  })
}

export function useTotalSupply(tokenAddress: `0x${string}` | undefined) {
  return useReadContract({
    address: tokenAddress,
    abi: GovernanceTokenABI,
    functionName: 'totalSupply',
    query: {
      enabled: !!tokenAddress,
    },
  })
}

export function useVotingPower(tokenAddress: `0x${string}` | undefined, account: `0x${string}` | undefined) {
  return useReadContract({
    address: tokenAddress,
    abi: GovernanceTokenABI,
    functionName: 'getVotes',
    args: account ? [account] : undefined,
    query: {
      enabled: !!tokenAddress && !!account,
    },
  })
}

export function useDelegates(tokenAddress: `0x${string}` | undefined, account: `0x${string}` | undefined) {
  return useReadContract({
    address: tokenAddress,
    abi: GovernanceTokenABI,
    functionName: 'delegates',
    args: account ? [account] : undefined,
    query: {
      enabled: !!tokenAddress && !!account,
    },
  })
}

export function useDelegate() {
  const { writeContract, data: hash, isPending, error } = useWriteContract()

  const { isLoading: isConfirming, isSuccess } = useWaitForTransactionReceipt({
    hash,
  })

  const delegate = (tokenAddress: `0x${string}`, delegatee: `0x${string}`) => {
    writeContract({
      address: tokenAddress,
      abi: GovernanceTokenABI,
      functionName: 'delegate',
      args: [delegatee],
    })
  }

  return { delegate, hash, isPending, isConfirming, isSuccess, error }
}
