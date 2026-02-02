# System Invariants

This document lists all system invariants that are tested and enforced in the ClawDAO protocol.

## Overview

Invariants are properties that must **always** hold true regardless of the sequence of operations performed on the contracts. These are tested using Foundry's invariant testing framework, which performs fuzz testing with stateful sequences of function calls.

## GovernanceToken Invariants

### INV-T1: Total Supply Cap
```
totalSupply() ≤ MAX_SUPPLY
```
**Description**: The total supply of governance tokens can never exceed the maximum supply cap of 1 million tokens (1e24 wei).

**Enforcement**: The `mint()` and `mintBatch()` functions check available supply before minting.

**Test**: `GovernanceTokenInvariantTest::invariant_totalSupplyNeverExceedsMaxSupply`

---

### INV-T2: Balance Conservation
```
Σ balanceOf(actor) ≤ totalSupply()
```
**Description**: The sum of all token balances equals the total supply. No tokens can be created or destroyed outside of minting.

**Enforcement**: Inherited from OpenZeppelin's ERC20 implementation.

**Test**: `GovernanceTokenInvariantTest::invariant_balancesSumToTotalSupply`

---

### INV-T3: Non-Zero Owner
```
owner() ≠ address(0)
```
**Description**: The token always has a valid owner (the DAOCore contract).

**Enforcement**: Ownable constructor requires non-zero owner.

**Test**: `GovernanceTokenInvariantTest::invariant_ownerIsNonZero`

---

## TaskManager Invariants

### INV-TM1: Forward Status Progression
```
status transitions: Active → Claimed → Completed
                    Active → Cancelled
                    Claimed → Cancelled
```
**Description**: Task status can only move forward in the lifecycle. A task cannot go from Claimed back to Active, or from Completed to any other state.

**Enforcement**: Each state transition function checks the current status before allowing the transition.

**Test**: `TaskManagerInvariantTest::invariant_taskStatusProgressesForward`

---

### INV-TM2: Terminal State Finality
```
if status ∈ {Completed, Cancelled}: no further transitions
```
**Description**: Once a task reaches Completed or Cancelled status, it cannot change state again.

**Enforcement**: `executeTask()` and `cancelTask()` check status and revert if already terminal.

**Test**: `TaskManagerInvariantTest::invariant_terminalStatesAreTerminal`

---

### INV-TM3: Executor Assignment Validity
```
status = Active ⟹ executor = address(0)
status ∈ {Claimed, Completed} ⟹ executor ≠ address(0)
```
**Description**: The executor field is only set when a task has been claimed. Active tasks have no executor.

**Enforcement**: `claimTask()` sets executor when transitioning from Active to Claimed.

**Test**: `TaskManagerInvariantTest::invariant_executorOnlySetForClaimedOrCompleted`

---

### INV-TM4: Monotonic Task ID
```
nextTaskId(t₁) ≤ nextTaskId(t₂) for t₁ < t₂
```
**Description**: The next task ID counter only increases. It never decreases or wraps around (within practical limits).

**Enforcement**: `createTask()` increments `nextTaskId` using `nextTaskId++`.

**Test**: `TaskManagerInvariantTest::invariant_nextTaskIdMonotonicallyIncreases`

---

### INV-TM5: Valid Proposer
```
taskId < nextTaskId ⟹ task.proposer ≠ address(0)
```
**Description**: Every created task has a non-zero proposer address.

**Enforcement**: Tasks are created by authorized agents who have non-zero addresses.

**Test**: `TaskManagerInvariantTest::invariant_proposerNonZeroForExistingTasks`

---

## DAOCore Invariants

### INV-DC1: Bidirectional Agent Mapping
```
isAuthorizedAgent(agentId) ∧ wallet = getAgentWallet(agentId) ⟹ getAgentId(wallet) = agentId
```
**Description**: If an agent is authorized, the wallet-to-agent and agent-to-wallet mappings are consistent.

**Enforcement**: `_authorizeAgentInternal()` sets both mappings atomically.

**Test**: `DAOCoreInvariantTest::invariant_authorizedAgentsHaveBidirectionalMapping`

---

### INV-DC2: Unique Wallet Mapping
```
getAgentId(wallet) ≠ 0 ⟹ getAgentWallet(getAgentId(wallet)) = wallet
```
**Description**: Each wallet maps to at most one agent. No wallet can be registered to multiple agents.

**Enforcement**: `_authorizeAgentInternal()` reverts if wallet is already registered.

**Test**: `DAOCoreInvariantTest::invariant_walletMapsToAtMostOneAgent`

---

### INV-DC3: Token Ownership Permanence
```
token.owner() = address(DAOCore)
```
**Description**: After initialization, the governance token is always owned by the DAOCore contract.

**Enforcement**: Ownership is transferred in factory and DAOCore has no function to transfer it away.

**Test**: `DAOCoreInvariantTest::invariant_tokenOwnershipRemainsWithDAOCore`

---

### INV-DC4: TaskManager Immutability
```
taskManager() is constant after initialize()
```
**Description**: The TaskManager address cannot be changed after the DAO is initialized.

**Enforcement**: `initialize()` can only be called once (checks `_taskManager == address(0)`).

**Test**: `DAOCoreInvariantTest::invariant_taskManagerImmutable`

---

## DAOFactory Invariants

### INV-F1: Consistent DAO Count
```
daoCount() = daos.length = getAllDAOs().length
```
**Description**: The DAO count accurately reflects the number of DAOs in the array.

**Enforcement**: `createDAO()` pushes to array and `daoCount()` returns array length.

**Test**: `DAOFactoryInvariantTest::invariant_daoCountEqualsArrayLength`

---

### INV-F2: Valid DAO Addresses
```
∀i < daoCount(): daos[i] ≠ address(0)
```
**Description**: All DAO addresses in the tracking array are valid (non-zero).

**Enforcement**: `createDAO()` only pushes successfully deployed DAO addresses.

**Test**: `DAOFactoryInvariantTest::invariant_allDAOAddressesNonZero`

---

### INV-F3: Immutable Registry Addresses
```
identityRegistry and reputationRegistry are constant
```
**Description**: The ERC-8004 registry addresses cannot change after factory deployment.

**Enforcement**: Both are declared as `immutable` in the contract.

**Test**: `DAOFactoryInvariantTest::invariant_registryAddressesImmutable`

---

## Running Invariant Tests

```bash
# Run all invariant tests
forge test --match-path "test/invariant/*" -vvv

# Run specific invariant test
forge test --match-contract GovernanceTokenInvariantTest -vvv

# Run with more fuzz runs for deeper testing
forge test --match-path "test/invariant/*" -vvv --fuzz-runs 1000
```

## Configuration

Invariant test configuration in `foundry.toml`:

```toml
[invariant]
runs = 256          # Number of invariant test runs
depth = 15          # Call sequence depth per run
fail_on_revert = false  # Continue on handler reverts
```

## Handler Contracts

Each contract has a corresponding handler that:
1. Exposes bounded actions the fuzzer can call
2. Tracks ghost variables for state verification
3. Manages test actors (agents, wallets)

| Contract | Handler |
|----------|---------|
| GovernanceToken | `GovernanceTokenHandler` |
| TaskManager | `TaskManagerHandler` |
| DAOCore | `DAOCoreHandler` |
| DAOFactory | `DAOFactoryHandler` |
