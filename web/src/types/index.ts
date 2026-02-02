export interface DAOAddresses {
  daoCore: `0x${string}`
  token: `0x${string}`
  taskManager: `0x${string}`
}

export interface DAOInfo {
  address: `0x${string}`
  name: string
  tokenAddress: `0x${string}`
  tokenName: string
  tokenSymbol: string
  taskManager: `0x${string}`
  totalSupply: bigint
}

export interface Agent {
  agentId: bigint
  wallet: `0x${string}`
  isAuthorized: boolean
}

export interface Proposal {
  id: bigint
  proposer: `0x${string}`
  targets: `0x${string}`[]
  values: bigint[]
  calldatas: `0x${string}`[]
  description: string
  state: number
  startBlock: bigint
  endBlock: bigint
  forVotes: bigint
  againstVotes: bigint
  abstainVotes: bigint
}

export interface Task {
  id: bigint
  proposer: `0x${string}`
  executor: `0x${string}`
  dataHash: `0x${string}`
  deadline: bigint
  status: number
}

export interface CreateDAOParams {
  name: string
  tokenName: string
  tokenSymbol: string
  callerAgentId: bigint
  initialAgentIds: bigint[]
  initialWallets: `0x${string}`[]
  initialTokenAmounts: bigint[]
  votingDelay: number
  votingPeriod: number
  proposalThreshold: bigint
}
