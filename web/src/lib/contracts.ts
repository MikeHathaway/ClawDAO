import DAOFactoryABI from './abis/DAOFactory.json'
import DAOCoreABI from './abis/DAOCore.json'
import GovernanceTokenABI from './abis/GovernanceToken.json'
import TaskManagerABI from './abis/TaskManager.json'

export { DAOFactoryABI, DAOCoreABI, GovernanceTokenABI, TaskManagerABI }

// Contract addresses - set via environment variables or update for deployment
export const FACTORY_ADDRESS = import.meta.env.VITE_FACTORY_ADDRESS as `0x${string}` | undefined
export const IDENTITY_REGISTRY = import.meta.env.VITE_IDENTITY_REGISTRY as `0x${string}` | undefined
export const REPUTATION_REGISTRY = import.meta.env.VITE_REPUTATION_REGISTRY as `0x${string}` | undefined

// Proposal states from OpenZeppelin Governor
export const ProposalState = {
  Pending: 0,
  Active: 1,
  Canceled: 2,
  Defeated: 3,
  Succeeded: 4,
  Queued: 5,
  Expired: 6,
  Executed: 7,
} as const

export const ProposalStateLabels: Record<number, string> = {
  0: 'Pending',
  1: 'Active',
  2: 'Canceled',
  3: 'Defeated',
  4: 'Succeeded',
  5: 'Queued',
  6: 'Expired',
  7: 'Executed',
}

export const ProposalStateColors: Record<number, string> = {
  0: 'bg-yellow-500/20 text-yellow-500',
  1: 'bg-blue-500/20 text-blue-500',
  2: 'bg-gray-500/20 text-gray-500',
  3: 'bg-red-500/20 text-red-500',
  4: 'bg-green-500/20 text-green-500',
  5: 'bg-purple-500/20 text-purple-500',
  6: 'bg-gray-500/20 text-gray-500',
  7: 'bg-emerald-500/20 text-emerald-500',
}

// Task states
export const TaskStatus = {
  Active: 0,
  Claimed: 1,
  Completed: 2,
  Cancelled: 3,
} as const

export const TaskStatusLabels: Record<number, string> = {
  0: 'Active',
  1: 'Claimed',
  2: 'Completed',
  3: 'Cancelled',
}

export const TaskStatusColors: Record<number, string> = {
  0: 'bg-blue-500/20 text-blue-500',
  1: 'bg-yellow-500/20 text-yellow-500',
  2: 'bg-green-500/20 text-green-500',
  3: 'bg-gray-500/20 text-gray-500',
}
