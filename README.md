# Pareidolia - Decentralized Esports Tournament Platform

A trustless, transparent smart contract system for organizing and managing esports tournaments on the Stacks blockchain with automated prize distribution.

## Overview

Pareidolia revolutionizes esports tournament management by eliminating the need for trusted intermediaries. Tournament organizers can create competitions, set prize structures, and manage participants while the smart contract automatically handles entry fees, prize pool accumulation, and reward distribution based on final rankings.

## Key Features

### 🎮 Tournament Management
- **Flexible Configuration**: Customize tournament size, entry fees, game types, and prize structures
- **Time-Locked Phases**: Automated progression through registration, active, and finalized states
- **Organizer Controls**: Create, start, finalize, and cancel tournaments with appropriate permissions

### 💰 Automated Prize Distribution
- **Basis Points Precision**: Accurate percentage-based prize allocation without decimal arithmetic
- **Multi-Tier Rewards**: Support for unlimited ranking positions with customizable prize percentages
- **One-Click Claims**: Winners can claim prizes instantly after tournament finalization
- **Fee Structure**: 2% platform fee + customizable organizer fee (max 10%)

### 🔒 Security & Trust
- **Role-Based Access Control**: Separate permissions for organizers, participants, and administrators
- **State Machine Protection**: Status-based validation prevents unauthorized state transitions
- **Double-Claim Prevention**: Built-in safeguards against prize exploitation
- **Entry Fee Escrow**: Funds held securely in contract until distribution

### 📊 Reputation System
- **Organizer Statistics**: Track tournaments created, completed, and total prize pools managed
- **Transparency**: All tournament data publicly queryable on-chain
- **Community Trust**: Build credibility through verifiable tournament history

## Architecture

### Core Components

**Data Structures**
- `tournaments`: Main tournament metadata and configuration
- `tournament-participants`: Registered player information
- `tournament-rankings`: Final placements and prize allocations
- `prize-structures`: Customizable reward distribution per rank
- `organizer-stats`: Reputation tracking for tournament creators

**Status Flow**
```
OPEN → ACTIVE → FINALIZED
   ↓
CANCELLED
```

### Economic Model

**Fee Distribution**
- Platform Fee: 2% (200 basis points)
- Organizer Fee: 0-10% (customizable, max 1000 basis points)
- Prize Pool: Remaining balance after fees

**Example**: 1000 STX prize pool with 5% organizer fee
- Platform: 20 STX (2%)
- Organizer: 50 STX (5%)
- Prizes: 930 STX (93%)

## Usage Guide

### Creating a Tournament

```clarity
(contract-call? .pareidolia create-tournament
  "Summer Championship"        ;; tournament name
  "League of Legends"          ;; game type
  u16                          ;; max participants
  u100000000                   ;; entry fee (100 STX in micro-STX)
  u500                         ;; organizer fee (5%)
  u144                         ;; registration duration (144 blocks ≈ 1 day)
  u72                          ;; tournament delay (72 blocks ≈ 12 hours)
)
```

### Setting Prize Structure

```clarity
;; 1st place: 50%
(contract-call? .pareidolia set-prize-structure u1 u1 u5000)

;; 2nd place: 30%
(contract-call? .pareidolia set-prize-structure u1 u2 u3000)

;; 3rd place: 20%
(contract-call? .pareidolia set-prize-structure u1 u3 u2000)
```

### Registering for a Tournament

```clarity
(contract-call? .pareidolia register-for-tournament
  u1                           ;; tournament ID
  "TeamAlpha"                  ;; team name
)
```

### Starting a Tournament

```clarity
;; Organizer starts after registration ends
(contract-call? .pareidolia start-tournament u1)
```

### Finalizing Results

```clarity
(contract-call? .pareidolia finalize-tournament
  u1                           ;; tournament ID
  (list
    { participant: 'SP2..., rank: u1 }
    { participant: 'SP3..., rank: u2 }
    { participant: 'SP4..., rank: u3 }
  )
)
```

### Claiming Prizes

```clarity
;; Winners claim their rewards
(contract-call? .pareidolia claim-prize u1)
```

## Read-Only Functions

### Query Tournament Information

```clarity
;; Get complete tournament details
(contract-call? .pareidolia get-tournament u1)

;; Check if address is registered
(contract-call? .pareidolia is-participant u1 'SP2...)

;; View participant details
(contract-call? .pareidolia get-participant-info u1 'SP2...)

;; Get ranking and prize info
(contract-call? .pareidolia get-participant-ranking u1 'SP2...)
```

### Calculate Prizes

```clarity
;; Calculate prize amount for specific rank
(contract-call? .pareidolia calculate-prize-amount u1 u1)

;; Get platform fees for tournament
(contract-call? .pareidolia get-platform-fees u1)
```

### Check Organizer Reputation

```clarity
(contract-call? .pareidolia get-organizer-stats 'SP2...)
```

## Administrative Functions

### Update Platform Settings

```clarity
;; Change treasury address (owner only)
(contract-call? .pareidolia update-platform-treasury 'SP...)

;; Emergency pause (owner only)
(contract-call? .pareidolia toggle-platform-pause)
```

### Cancel Tournament

```clarity
;; Organizer can cancel unfinalised tournaments
(contract-call? .pareidolia cancel-tournament u1)
```

## Smart Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `PLATFORM_FEE_BPS` | 200 | 2% platform fee in basis points |
| `MAX_ORGANIZER_FEE_BPS` | 1000 | Maximum 10% organizer fee |
| `BASIS_POINTS` | 10000 | 100% = 10000 basis points |
| `STATUS_OPEN` | 1 | Tournament accepting registrations |
| `STATUS_ACTIVE` | 2 | Tournament in progress |
| `STATUS_FINALIZED` | 3 | Results submitted, prizes claimable |
| `STATUS_CANCELLED` | 4 | Tournament cancelled |

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `ERR_UNAUTHORIZED` | Caller lacks required permissions |
| u101 | `ERR_TOURNAMENT_NOT_FOUND` | Invalid tournament ID |
| u102 | `ERR_TOURNAMENT_FULL` | Maximum participants reached |
| u103 | `ERR_ALREADY_REGISTERED` | Duplicate registration attempt |
| u104 | `ERR_REGISTRATION_CLOSED` | Registration period ended |
| u105 | `ERR_TOURNAMENT_NOT_STARTED` | Tournament not yet active |
| u106 | `ERR_TOURNAMENT_ALREADY_STARTED` | Cannot modify active tournament |
| u107 | `ERR_INVALID_PARTICIPANT` | Participant not found |
| u108 | `ERR_INVALID_PRIZE_STRUCTURE` | Prize percentages don't add up |
| u109 | `ERR_INSUFFICIENT_BALANCE` | Insufficient funds for operation |
| u110 | `ERR_TOURNAMENT_NOT_FINALIZED` | Results not yet submitted |
| u111 | `ERR_ALREADY_FINALIZED` | Tournament already completed |
| u112 | `ERR_INVALID_RANKINGS` | Invalid ranking data |
| u113 | `ERR_PRIZE_ALREADY_CLAIMED` | Prize already withdrawn |
| u114 | `ERR_NOT_ELIGIBLE` | Not eligible for prize |
| u115 | `ERR_TOURNAMENT_CANCELLED` | Tournament was cancelled |
| u116 | `ERR_INVALID_STATUS` | Invalid tournament state |
| u117 | `ERR_MINIMUM_PARTICIPANTS` | Need minimum 2 participants |
| u118 | `ERR_INVALID_ENTRY_FEE` | Entry fee validation failed |
| u119 | `ERR_ORGANIZER_FEE_TOO_HIGH` | Organizer fee exceeds 10% |

## Use Cases

### Community Gaming Tournaments
Local gaming communities can organize small-scale tournaments without requiring trusted prize holders or complex payment systems.

### Esports Organizations
Professional tournament organizers can leverage transparent on-chain records to build reputation and attract higher-value competitions.

### Sponsored Competitions
Brands can sponsor tournaments by depositing prize pools directly, with automated distribution ensuring winners receive rewards instantly.

### League Systems
Recurring seasonal leagues can be managed efficiently with historical data available on-chain for rankings and statistics.

### Cross-Game Platforms
Tournament organizers can host competitions across multiple games using the flexible game-type field for categorization.

## Security Considerations

### Access Control
- Tournament organizers have exclusive rights to start, finalize, and cancel their tournaments
- Only registered participants can claim prizes
- Platform owner controls treasury and emergency pause functionality

### State Validation
- All state transitions validate current status before execution
- Time-based checks prevent premature tournament progression
- Participant limits enforced at registration time

### Fund Safety
- Entry fees immediately transferred to contract escrow
- Prize distributions only possible after finalization
- Double-claim protection on all prize withdrawals
- Emergency pause available for critical situations

### Economic Safeguards
- Organizer fees capped at 10% to prevent exploitation
- Prize structure validation ensures percentages don't exceed 100%
- Minimum participant requirements prevent single-player tournaments

## Gas Optimization

### Efficient Data Structures
- Minimal map nesting reduces read/write costs
- Direct principal lookups avoid iteration
- Basis points eliminate floating-point calculations

### Batch Operations
- Ranking processing uses fold for single-pass execution
- Prize calculations cached in rankings map
- Status updates combined with related operations

### Strategic Caching
- Tournament metadata stored once, referenced multiple times
- Participant counts maintained incrementally
- Organizer statistics updated in batch

## Integration Examples

### Front-End Integration

**TypeScript/JavaScript**
```javascript
import { makeContractCall, broadcastTransaction } from '@stacks/transactions';

async function registerForTournament(tournamentId, teamName, network) {
  const txOptions = {
    contractAddress: 'SP2...',
    contractName: 'pareidolia',
    functionName: 'register-for-tournament',
    functionArgs: [uintCV(tournamentId), stringAsciiCV(teamName)],
    network,
    senderKey: privateKey,
  };
  
  const transaction = await makeContractCall(txOptions);
  return broadcastTransaction(transaction, network);
}
```

### Backend Monitoring

**Node.js Event Listener**
```javascript
const { StacksApiWebSocketClient } = require('@stacks/blockchain-api-client');

const client = new StacksApiWebSocketClient();

client.subscribeAddressTransactions('SP2...', event => {
  if (event.tx_type === 'contract_call') {
    // Process tournament events
    handleTournamentUpdate(event);
  }
});
```

## Roadmap

### Phase 1 (Current)
- ✅ Core tournament lifecycle management
- ✅ Automated prize distribution
- ✅ Basic reputation system
- ✅ Security hardening

### Phase 2 (Planned)
- Multi-token support (SIP-010 fungible tokens)
- Team-based tournaments (multi-participant entities)
- Bracket generation and automatic progression
- Integration with gaming APIs for result verification

### Phase 3 (Future)
- NFT trophies and achievement badges
- Governance token for platform decisions
- Staking mechanisms for organizer deposits
- Cross-chain tournament bridges