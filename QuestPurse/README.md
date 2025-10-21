# QuestPurse - Tournament Prize Distribution Protocol

A Clarity smart contract for managing prize pools and distributing rewards in competitive gaming tournaments on the Stacks blockchain.

## Overview

QuestPurse provides a transparent, automated system for tournament organizers to register winners, manage prize pools, and distribute winnings based on customizable prize structures. The protocol supports up to 8 ranking tiers with flexible prize allocation using percentage-based shares and caps.

## Features

- **Flexible Prize Structure**: Support for up to 8 ranking positions with customizable prize shares
- **Percentage-Based Distribution**: Allocate prizes as percentages (basis points) of the total prize pool
- **Prize Caps**: Set maximum prize limits for each rank to prevent overallocation
- **Eligibility Management**: Enable or disable prize eligibility for specific winners
- **Transparent Tracking**: View total winnings, prize pool status, and tournament statistics
- **Secure Authorization**: Only the tournament host can manage winners and distributions

## Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `ERR-NO-PERMISSION` | u600 | Unauthorized access attempt |
| `ERR-BAD-INPUT` | u601 | Invalid input parameters |
| `ERR-RANK-OVERFLOW` | u602 | Exceeded maximum ranking tiers |
| `ERR-EMPTY-PURSE` | u603 | No funds available for distribution |
| `ERR-INVALID-PRIZE-SHARE` | u604 | Prize share out of valid range |
| `MAX-RANKING-TIERS` | u8 | Maximum number of ranking positions |

## Data Structures

### Prize Rankings Map
```clarity
{
  champion: principal,      // Winner's wallet address
  prize-share: uint,        // Prize percentage (0-10000 basis points)
  prize-cap: uint,          // Maximum prize amount in microSTX
  total-winnings: uint,     // Cumulative winnings across tournaments
  eligible: bool            // Whether winner can receive prizes
}
```

### Contract Variables
- `rank-count`: Number of registered winners
- `prize-purse`: Current available prize pool
- `total-prizes`: Cumulative prizes distributed
- `tournament-id`: Sequential tournament counter

## Public Functions

### `register-winner`
Register a tournament winner with their prize allocation.

**Parameters:**
- `champion` (principal): Winner's wallet address
- `prize-share` (uint): Prize percentage in basis points (1-10000, where 10000 = 100%)
- `prize-cap` (uint): Maximum prize in microSTX

**Returns:** `(ok rank-id)` or error

**Authorization:** Tournament host only

**Example:**
```clarity
;; Register 1st place with 50% share, 1000 STX cap
(contract-call? .questpurse register-winner 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u5000 u1000000000)
```

### `update-eligibility`
Enable or disable prize eligibility for a specific rank.

**Parameters:**
- `rank-id` (uint): Ranking position (1-8)
- `eligible` (bool): Eligibility status

**Returns:** `(ok true)` or error

**Authorization:** Tournament host only

### `add-to-purse`
Add funds to the prize pool.

**Parameters:**
- `amount` (uint): Amount in microSTX to add

**Returns:** `(ok amount)` or error

**Note:** Transfers STX from caller to contract

### `award-prizes`
Distribute prizes to all eligible winners based on current prize pool.

**Returns:** `(ok tournament-id)` or error

**Authorization:** Anyone can call (useful for automated distributions)

**Process:**
1. Validates prize pool is not empty
2. Calculates prizes for each rank based on shares and caps
3. Transfers STX to eligible winners
4. Updates total winnings
5. Increments tournament ID
6. Resets prize pool to zero

## Read-Only Functions

### `get-ranking`
Retrieve information about a specific rank.

**Parameters:**
- `rank-id` (uint): Ranking position to query

**Returns:** Ranking details or `none`

### `tournament-stats`
Get overall tournament statistics.

**Returns:**
```clarity
{
  winners: uint,        // Number of registered winners
  total-prizes: uint,   // All-time prize distribution
  prize-purse: uint,    // Current available pool
  tournament-id: uint   // Current tournament number
}
```

### `all-rankings`
Retrieve all ranking positions (1-8) at once.

**Returns:** List of optional ranking data

## Prize Calculation Logic

Prizes are calculated using the following formula:

```
prize = (prize-purse × prize-share) ÷ 10000
final-prize = min(prize, prize-cap)
```

**Example:**
- Prize pool: 1000 STX
- Rank 1 share: 5000 (50%)
- Rank 1 cap: 400 STX
- Calculation: (1000 × 5000) ÷ 10000 = 500 STX
- Final prize: min(500, 400) = **400 STX** (capped)

## Usage Example

### Setting Up a Tournament

```clarity
;; 1. Register winners (as tournament host)
(contract-call? .questpurse register-winner 'ST1... u5000 u500000000)  ;; 1st: 50%, max 500 STX
(contract-call? .questpurse register-winner 'ST2... u3000 u300000000)  ;; 2nd: 30%, max 300 STX
(contract-call? .questpurse register-winner 'ST3... u2000 u200000000)  ;; 3rd: 20%, max 200 STX

;; 2. Add funds to prize pool
(contract-call? .questpurse add-to-purse u1000000000)  ;; 1000 STX

;; 3. Distribute prizes
(contract-call? .questpurse award-prizes)

;; 4. Check statistics
(contract-call? .questpurse tournament-stats)
```

## Security Considerations

1. **Authorization**: Only the tournament host (contract deployer) can register winners and update eligibility
2. **Prize Validation**: Prize shares must be between 1 and 10000 basis points
3. **Overflow Protection**: Limited to 8 ranking tiers maximum
4. **Cap Protection**: Prize caps prevent excessive payouts even with large pools
5. **Empty Pool Guard**: Cannot distribute prizes from an empty purse

## Important Notes

- **Basis Points**: Prize shares use basis points (1/100th of a percent). 10000 = 100%, 5000 = 50%, 100 = 1%
- **MicroSTX**: All amounts are in microSTX (1 STX = 1,000,000 microSTX)
- **Cumulative Tracking**: `total-winnings` tracks all-time winnings across multiple tournaments
- **Pool Reset**: Prize purse resets to zero after each distribution
- **Non-Refundable**: Once funds are added to the purse, they can only be distributed to winners
