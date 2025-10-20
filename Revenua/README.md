# Revenua Smart Contract

A transparent and automated revenue-sharing smart contract for teams on the Stacks blockchain. RevenuePool enables organizations to create distribution pools, manage team member allocations, and execute fair revenue distributions with complete on-chain transparency.

## Overview

Revenua is a Clarity smart contract that facilitates transparent revenue distribution among team members on the Stacks blockchain. It allows organizers to create revenue pools with predefined allocation percentages and automatically distribute STX tokens to team members based on their shares.

### Key Benefits

- **Transparency**: All distributions are recorded on-chain
- **Automation**: Revenue splits calculated and executed automatically
- **Flexibility**: Support for up to 20 members per pool with customizable allocations
- **Accountability**: Accumulated revenue tracked per member
- **Control**: Organizers can pause pools and adjust allocations

## Features

- **Multi-Pool Support**: Create and manage multiple revenue pools
- **Basis Point Allocations**: Define member shares using basis points (1 bp = 0.01%)
- **Automatic Distribution**: Distribute revenue to all members in a single transaction
- **Member Tracking**: Track accumulated revenue per member over time
- **Pool Management**: Toggle pool operational status and adjust member allocations
- **Flexible Distribution**: Distribute entire balance or specify exact amounts

## How It Works

### Allocation Model

RevenuePool uses basis points (bp) for allocation precision:
- Total allocations must equal **10,000 basis points** (100%)
- 1 basis point = 0.01%
- Example: 2,500 bp = 25%

### Distribution Flow

1. **Pool Creation**: Organizer creates a pool with team name and member allocations
2. **Revenue Collection**: Revenue accumulates in the distributor's wallet
3. **Distribution**: Organizer triggers distribution, and funds are automatically split according to allocations
4. **Tracking**: Each member's accumulated revenue is updated on-chain

## Installation

### Prerequisites

- Stacks blockchain development environment
- Clarity CLI or Clarinet for testing and deployment

### Deployment

```bash
# Using Clarinet
clarinet contract publish revenue-pool.clar

# Or deploy via Stacks explorer
# Upload the contract file and deploy to mainnet/testnet
```

## Usage

### Creating a Pool

Create a new revenue pool with team members and their allocation percentages:

```clarity
(contract-call? .revenue-pool create-pool
  "Marketing Team"
  (list
    { member: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM, allocation: u4000 }  ;; 40%
    { member: 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG, allocation: u3500 }  ;; 35%
    { member: 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC, allocation: u2500 }  ;; 25%
  )
)
;; Returns: (ok u0) - Pool ID
```

### Distributing Revenue

#### Option 1: Distribute Entire Balance

Distribute the entire STX balance of the transaction sender:

```clarity
(contract-call? .revenue-pool share-revenue
  u0  ;; pool-id
  (list
    { member: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM, allocation: u4000 }
    { member: 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG, allocation: u3500 }
    { member: 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC, allocation: u2500 }
  )
)
```

#### Option 2: Distribute Specified Amount

Distribute a specific amount of STX:

```clarity
(contract-call? .revenue-pool share-revenue-specified
  u0  ;; pool-id
  u1000000  ;; 1 STX (in microSTX)
  (list
    { member: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM, allocation: u4000 }
    { member: 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG, allocation: u3500 }
    { member: 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC, allocation: u2500 }
  )
)
```

### Managing Pools

#### Toggle Pool Status

Pause or reactivate a pool (organizer only):

```clarity
(contract-call? .revenue-pool toggle-pool-operational u0)
```

#### Adjust Member Allocation

Change a member's allocation percentage (organizer only):

```clarity
(contract-call? .revenue-pool adjust-member-allocation
  u0  ;; pool-id
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; member
  u5000  ;; new allocation (50%)
)
```

**Note**: After adjusting allocations, ensure the total still equals 10,000 bp before the next distribution.

## Contract Functions

### Public Functions

#### `create-pool`
Creates a new revenue pool with specified team members and allocations.

**Parameters:**
- `team-name`: (string-ascii 50) - Name of the team/pool
- `members`: (list 20) - List of member/allocation pairs

**Returns:** `(ok uint)` - Pool ID

**Requirements:**
- Members list must not be empty
- Total allocations must equal 10,000 bp

---

#### `share-revenue`
Distributes the entire STX balance of the sender to pool members.

**Parameters:**
- `pool-id`: uint - ID of the pool
- `members`: (list 20) - List of member/allocation pairs

**Returns:** `(ok bool)` - Success status

**Requirements:**
- Pool must exist and be operational
- Sender must have STX balance > 0
- Allocations must sum to 10,000 bp

---

#### `share-revenue-specified`
Distributes a specified amount of STX to pool members.

**Parameters:**
- `pool-id`: uint - ID of the pool
- `revenue-total`: uint - Amount to distribute (in microSTX)
- `members`: (list 20) - List of member/allocation pairs

**Returns:** `(ok bool)` - Success status

**Requirements:**
- Pool must exist and be operational
- Amount must be greater than 0
- Sender must have sufficient balance
- Allocations must sum to 10,000 bp

---

#### `toggle-pool-operational`
Toggles the operational status of a pool.

**Parameters:**
- `pool-id`: uint - ID of the pool

**Returns:** `(ok bool)` - Success status

**Requirements:**
- Caller must be the pool organizer

---

#### `adjust-member-allocation`
Updates a member's allocation percentage.

**Parameters:**
- `pool-id`: uint - ID of the pool
- `member`: principal - Member address
- `new-allocation`: uint - New allocation in basis points

**Returns:** `(ok bool)` - Success status

**Requirements:**
- Caller must be the pool organizer
- Member must exist in the pool
- New allocation must be ≤ 10,000 bp

---

### Read-Only Functions

#### `lookup-pool`
Retrieves pool information by ID.

**Parameters:** `pool-id`: uint

**Returns:** Pool details or none

---

#### `lookup-member-info`
Retrieves member information for a specific pool.

**Parameters:** 
- `pool-id`: uint
- `member`: principal

**Returns:** Member allocation and accumulated revenue

---

#### `lookup-organizer-pool`
Retrieves a specific pool ID for an organizer by position.

**Parameters:**
- `organizer`: principal
- `position`: uint

**Returns:** Pool ID or none

---

#### `lookup-organizer-pool-count`
Gets the total number of pools created by an organizer.

**Parameters:** `organizer`: principal

**Returns:** uint - Pool count

---

#### `get-pool-sequence`
Returns the next pool ID to be assigned.

**Returns:** uint - Next pool ID

---

#### `calculate-share`
Calculates a member's share based on total revenue and allocation.

**Parameters:**
- `revenue-total`: uint
- `allocation-rate`: uint

**Returns:** uint - Calculated share

## Data Structures

### Pool Structure
```clarity
{
  organizer: principal,
  team-name: (string-ascii 50),
  operational: bool
}
```

### Member Structure
```clarity
{
  allocation: uint,
  accumulated-revenue: uint
}
```

### Member Input Structure
```clarity
{
  member: principal,
  allocation: uint
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u300 | `err-manager-only` | Operation requires manager privileges |
| u301 | `err-pool-missing` | Pool does not exist or is inactive |
| u302 | `err-pool-duplicate` | Pool already exists |
| u303 | `err-invalid-allocation` | Allocations don't sum to 10,000 bp |
| u304 | `err-invalid-members` | Members list is invalid or empty |
| u305 | `err-permission-denied` | Caller lacks required permissions |
| u306 | `err-balance-too-low` | Insufficient balance for distribution |
| u307 | `err-distribution-error` | Error during revenue distribution |
| u308 | `err-amount-invalid` | Invalid amount specified |

## Examples

### Example 1: Startup Equity Distribution

```clarity
;; Create pool for startup founders
(contract-call? .revenue-pool create-pool
  "Startup Founders"
  (list
    { member: 'ST1FOUNDER1, allocation: u5000 }  ;; CEO - 50%
    { member: 'ST2FOUNDER2, allocation: u3000 }  ;; CTO - 30%
    { member: 'ST3FOUNDER3, allocation: u2000 }  ;; CFO - 20%
  )
)

;; Distribute monthly revenue of 10 STX
(contract-call? .revenue-pool share-revenue-specified
  u0
  u10000000  ;; 10 STX in microSTX
  (list
    { member: 'ST1FOUNDER1, allocation: u5000 }
    { member: 'ST2FOUNDER2, allocation: u3000 }
    { member: 'ST3FOUNDER3, allocation: u2000 }
  )
)
;; Result: CEO gets 5 STX, CTO gets 3 STX, CFO gets 2 STX
```

### Example 2: Content Creator Collective

```clarity
;; Create pool for content creators
(contract-call? .revenue-pool create-pool
  "Creator Collective"
  (list
    { member: 'ST1CREATOR1, allocation: u2500 }  ;; 25%
    { member: 'ST2CREATOR2, allocation: u2500 }  ;; 25%
    { member: 'ST3CREATOR3, allocation: u2500 }  ;; 25%
    { member: 'ST4CREATOR4, allocation: u2500 }  ;; 25%
  )
)
```

### Example 3: Querying Pool Information

```clarity
;; Get pool details
(contract-call? .revenue-pool lookup-pool u0)

;; Check member's accumulated revenue
(contract-call? .revenue-pool lookup-member-info u0 'ST1MEMBER)

;; Get total pools created by organizer
(contract-call? .revenue-pool lookup-organizer-pool-count 'ST1ORGANIZER)
```

## Security Considerations

### Best Practices

1. **Allocation Verification**: Always ensure allocations sum to exactly 10,000 bp before distribution
2. **Pool Status**: Check pool operational status before attempting distributions
3. **Balance Verification**: Verify sufficient balance before calling distribution functions
4. **Member List Consistency**: Use the same member list structure for all operations on a pool
5. **Access Control**: Only pool organizers can modify pool settings

### Known Limitations

1. **Maximum Members**: Each pool supports up to 20 members
2. **Allocation Adjustments**: Adjusting individual allocations doesn't automatically rebalance the pool
3. **STX Only**: Currently supports only STX token distributions
4. **No Removal**: Members cannot be removed once added (can set allocation to 0)

### Audit Recommendations

- Verify all allocation sums before production use
- Test edge cases with minimum and maximum values
- Review organizer access control implementations
- Monitor gas costs for large member lists

## Testing

### Unit Tests

```clarity
;; Test pool creation
(define-test create-pool-success
  (let ((pool-id (unwrap! (contract-call? .revenue-pool create-pool
    "Test Pool"
    (list
      { member: 'ST1TEST, allocation: u5000 }
      { member: 'ST2TEST, allocation: u5000 }
    )
  ) false)))
    (asserts! (is-eq pool-id u0) false)
    true
  )
)

;; Test invalid allocation
(define-test create-pool-invalid-allocation
  (match (contract-call? .revenue-pool create-pool
    "Test Pool"
    (list
      { member: 'ST1TEST, allocation: u5000 }
      { member: 'ST2TEST, allocation: u4000 }  ;; Only sums to 9000
    )
  )
    success false
    error (is-eq error err-invalid-allocation)
  )
)
```

### Integration Testing

Test the complete flow from pool creation to revenue distribution using Clarinet or a testnet environment.