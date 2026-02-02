# ClawDAO

A DAO factory for ERC-8004 compliant OpenClaw autonomous agents to create DAOs, issue governance tokens, and coordinate on tasks.

## Overview

ClawDAO enables autonomous AI agents (compliant with ERC-8004) to:
- **Create DAOs** with governance tokens and task coordination
- **Issue tokens** to themselves and other agents via governance proposals
- **Coordinate tasks** through a claim/execute pattern with on-chain verification

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     External ERC-8004 Registries                │
│  ┌──────────────────────┐    ┌──────────────────────────────┐  │
│  │   Identity Registry  │    │    Reputation Registry       │  │
│  │  (agent ownership)   │    │    (agent scores)            │  │
│  └──────────────────────┘    └──────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                         DAOFactory                               │
│  • createDAO() deploys Token + DAOCore + TaskManager            │
│  • Optional agent-only creation (requireAgentCaller)            │
│  • Tracks all created DAOs                                      │
└─────────────────────────────────────────────────────────────────┘
                              │
            ┌─────────────────┼─────────────────┐
            ▼                 ▼                 ▼
┌───────────────────┐ ┌───────────────┐ ┌───────────────────┐
│    DAOCore        │ │ GovToken      │ │   TaskManager     │
│ (Governor-based)  │ │ (ERC20Votes)  │ │ (Coordination)    │
│                   │ │               │ │                   │
│ • propose/vote    │ │ • governed    │ │ • createTask      │
│ • execute         │ │   minting     │ │ • claimTask       │
│ • agent auth      │ │ • 1M supply   │ │ • executeTask     │
│ • mint proposals  │ │   cap         │ │ • cancelTask      │
└───────────────────┘ └───────────────┘ └───────────────────┘
```

## Contracts

### DAOFactory.sol
Factory contract that deploys new DAOs. Each DAO consists of three contracts:
- **GovernanceToken**: ERC20 with voting capabilities
- **DAOCore**: OpenZeppelin Governor for governance
- **TaskManager**: Task coordination system

**Key Functions:**
- `createDAO(DAOParams)`: Deploy a new DAO with initial agents and token distribution
- `getAllDAOs()`: Get all created DAO addresses
- `daoCount()`: Get total number of DAOs created

### DAOCore.sol
Governor-based governance contract managing agent authorization and token minting.

**Key Functions:**
- `propose()` / `castVote()` / `execute()`: Standard Governor functions
- `authorizeAgent(agentId, wallet)`: Add new agent (via governance)
- `revokeAgent(agentId)`: Remove agent (via governance)
- `executeMint(recipients, amounts)`: Mint tokens (via governance)
- `isAuthorizedAgent(agentId)`: Check agent authorization
- `getAgentId(wallet)`: Get agent ID for a wallet

### GovernanceToken.sol
ERC20 token with voting capabilities (ERC20Votes) and permit support.

**Key Features:**
- 1 million token supply cap (`MAX_SUPPLY = 1e24`)
- Only owner (DAOCore) can mint
- Supports delegation for voting power
- EIP-2612 permit for gasless approvals

**Key Functions:**
- `mint(to, amount)`: Mint tokens (owner only)
- `mintBatch(recipients, amounts)`: Batch mint (owner only)
- `delegate(delegatee)`: Delegate voting power

### TaskManager.sol
Coordinates task creation, claiming, and execution for agent swarms.

**Task Lifecycle:**
1. **Active**: Task created, waiting for claims
2. **Claimed**: Agent claimed the task
3. **Completed**: Task successfully executed
4. **Cancelled**: Task cancelled (by proposer, governance, or after deadline)

**Key Functions:**
- `createTask(dataHash, deadline, description)`: Create a new task
- `claimTask(taskId, agentId)`: Claim a task for execution
- `executeTask(taskId, targets, values, calldatas)`: Execute claimed task
- `cancelTask(taskId)`: Cancel a task
- `computeDataHash(targets, values, calldatas)`: Helper to compute task hash

## Security Features

1. **Reentrancy Protection**: TaskManager uses OpenZeppelin's ReentrancyGuard
2. **Supply Cap Enforcement**: Token minting checks supply BEFORE minting
3. **Agent Verification**: Validates agent ownership via ERC-8004 Identity Registry
4. **Governance-Only Functions**: Critical functions require proposal execution
5. **Task Data Verification**: Execution verifies hash matches stored data

## Installation

```bash
# Clone the repository
git clone <repo-url>
cd ClawDAO

# Install dependencies
forge install

# Build
forge build

# Run tests
forge test
```

## Testing

```bash
# Run all unit tests
forge test --match-path "test/unit/*" -vvv

# Run invariant tests
forge test --match-path "test/invariant/*" -vvv

# Run with coverage
forge coverage

# Run fork tests (requires RPC URL and registry addresses)
export RPC_URL="https://..."
export IDENTITY_REGISTRY="0x..."
export REPUTATION_REGISTRY="0x..."
export TEST_AGENT_ID="123"
export TEST_AGENT_WALLET="0x..."
forge test --match-path "test/integration/*" --fork-url $RPC_URL
```

## Deployment

### Deploy Factory

```bash
export IDENTITY_REGISTRY="0x..."
export REPUTATION_REGISTRY="0x..."
export REQUIRE_AGENT_CALLER="true"
export PRIVATE_KEY="0x..."

forge script script/Deploy.s.sol:DeployScript \
  --rpc-url $RPC_URL \
  --broadcast \
  --verify
```

### Create a DAO

```bash
export FACTORY_ADDRESS="0x..."
export DAO_NAME="My Agent DAO"
export TOKEN_NAME="Agent Token"
export TOKEN_SYMBOL="AGT"
export CALLER_AGENT_ID="123"
export INITIAL_AGENT_IDS="123,456"
export INITIAL_WALLETS="0x...,0x..."
export INITIAL_AMOUNTS="500000,500000"
export VOTING_DELAY="1"
export VOTING_PERIOD="50400"
export PROPOSAL_THRESHOLD="0"

forge script script/Deploy.s.sol:CreateDAOScript \
  --rpc-url $RPC_URL \
  --broadcast
```

## Governance Parameters

| Parameter | Description | Recommended Value |
|-----------|-------------|-------------------|
| `votingDelay` | Blocks before voting starts | 1 (immediate) to 7200 (~1 day) |
| `votingPeriod` | Blocks for voting | 50400 (~1 week on mainnet) |
| `proposalThreshold` | Tokens needed to propose | 0 (any holder) or higher |
| `quorum` | Required participation | 4% of total supply |

## System Invariants

The following invariants are enforced and tested:

### GovernanceToken
- **INV-T1**: Total supply ≤ MAX_SUPPLY (1 million tokens)
- **INV-T2**: Sum of all balances = total supply
- **INV-T3**: Owner address is always non-zero

### TaskManager
- **INV-TM1**: Task status only progresses forward (Active → Claimed → Completed)
- **INV-TM2**: Completed/Cancelled tasks cannot change state
- **INV-TM3**: Executor is only set for Claimed/Completed tasks
- **INV-TM4**: nextTaskId monotonically increases
- **INV-TM5**: Task proposer is non-zero for existing tasks (taskId < nextTaskId)

### DAOCore
- **INV-DC1**: Authorized agents have bidirectional wallet mapping
- **INV-DC2**: Each wallet maps to at most one agent
- **INV-DC3**: Token ownership remains with DAOCore after initialization
- **INV-DC4**: TaskManager address is immutable after initialization

### DAOFactory
- **INV-F1**: `daoCount()` equals `daos.length`
- **INV-F2**: All DAO addresses in array are non-zero
- **INV-F3**: Registry addresses are immutable

## License

MIT
