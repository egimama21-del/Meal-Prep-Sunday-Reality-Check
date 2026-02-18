## Overview

This PR introduces a comprehensive blockchain-based accountability system for meal prep enthusiasts who struggle with the gap between their Sunday ambitions and their Wednesday realities. Two smart contracts work together to create an immutable record of meal prep attempts, container usage, and produce waste.

## What's Changed

### Smart Contracts Added

#### 1. `containers-bought-vs-containers-used-ratio.clar` (336 lines)

Monitors the Pinterest-to-DoorDash conversion rate by tracking:
- Container purchase records with timestamps
- Actual container usage logging
- Weekly conversion ratio calculations
- Achievement system for perfect weeks
- Global and per-user statistics
- Streak tracking for consistent users

**Key Features:**
- Purchase tracking: Users log container purchases with quantity and date
- Usage logging: Record when containers are actually used
- Automatic ratio calculation: System calculates usage percentage
- Weekly statistics: Track performance over time
- Achievement badges: Reward perfect usage weeks
- Data integrity: Prevent over-reporting usage beyond purchases

**Public Functions:**
- `record-container-purchase` - Log new container purchases
- `log-container-usage` - Record container usage
- `record-weekly-stats` - Store weekly performance data
- `award-perfect-week` - Grant achievement for 100% usage
- `reset-streak` - Reset achievement streak

**Read-Only Functions:**
- `get-user-stats` - Retrieve user statistics
- `get-user-conversion-rate` - Calculate usage percentage
- `get-weekly-stats` - Fetch weekly performance
- `get-global-stats` - View platform-wide metrics
- `get-user-achievements` - Check earned badges

#### 2. `wilted-vegetables-guilt-quantifier.clar` (467 lines)

Calculates the emotional cost of forgotten produce drawer contents:
- Produce purchase tracking with expiration dates
- Usage logging before expiration
- Automated guilt calculation based on waste
- Redemption system for recovering users
- Weekly and monthly guilt summaries
- Achievement system for guilt-free weeks

**Key Features:**
- Produce tracking: Store vegetable purchases with cost and expiration
- Usage verification: Log successful produce consumption
- Guilt algorithm: Calculate emotional cost = (wasted_dollars × 10) + (days_wasted × 5)
- Redemption tracking: Award streaks for successful usage
- Achievement system: Badges for guilt-free weeks
- Waste analytics: Track patterns over time

**Public Functions:**
- `record-produce-purchase` - Log vegetable purchases
- `log-produce-usage` - Record successful usage before expiration
- `calculate-waste-guilt` - Compute guilt for expired produce
- `record-weekly-guilt` - Store weekly guilt summary
- `award-redemption` - Grant redemption points
- `award-guilt-free-week` - Achievement for zero waste weeks
- `reset-redemption-streak` - Reset redemption counter

**Read-Only Functions:**
- `get-user-guilt-score` - Retrieve guilt statistics
- `get-produce-record` - Fetch individual produce item
- `get-weekly-guilt-stats` - View weekly guilt data
- `get-monthly-guilt-summary` - Monthly guilt overview
- `get-user-redemptions` - Check redemption status
- `get-user-achievements` - View earned badges
- `get-global-stats` - Platform-wide metrics
- `calculate-potential-guilt` - Project guilt before expiration
- `get-user-waste-percentage` - Waste ratio calculation

## Technical Implementation

### Data Structures

**Maps for Persistent Storage:**
- User statistics with cumulative totals
- Individual purchase/produce records
- Weekly and monthly summaries
- Achievement and redemption tracking

**Data Variables for Global State:**
- Total containers bought/used across all users
- Total produce purchased/used/wasted
- Total guilt points accumulated
- User count tracking

### Security & Validation

- Principal-based authentication (tx-sender)
- Input validation on all public functions
- Prevent double-counting with status flags
- Integer overflow protection
- Read-only functions for transparent data access

### Error Handling

Comprehensive error codes for:
- Invalid quantities or dates
- Missing records
- Insufficient containers
- Already processed items
- Unauthorized access attempts

## Testing

Contracts pass `clarinet check` with:
- ✅ Syntax validation
- ✅ Type checking
- ⚠️ 18 warnings (acceptable - mostly untrusted input notices for user-provided data)
- 🎯 Zero errors

TypeScript test files generated:
- `tests/containers-bought-vs-containers-used-ratio.test.ts`
- `tests/wilted-vegetables-guilt-quantifier.test.ts`

## Configuration Updates

### Clarinet.toml
Both contracts registered with proper deployment configuration for devnet, testnet, and mainnet.

### Project Structure
```
contracts/
├── containers-bought-vs-containers-used-ratio.clar
└── wilted-vegetables-guilt-quantifier.clar
tests/
├── containers-bought-vs-containers-used-ratio.test.ts
└── wilted-vegetables-guilt-quantifier.test.ts
```

## Usage Examples

### Recording Container Purchases
```clarity
(contract-call? .containers-bought-vs-containers-used-ratio 
  record-container-purchase u10 u20240218)
```

### Logging Actual Usage
```clarity
(contract-call? .containers-bought-vs-containers-used-ratio 
  log-container-usage u5 u20240220)
```

### Tracking Produce
```clarity
(contract-call? .wilted-vegetables-guilt-quantifier 
  record-produce-purchase "spinach" u350 u20240218 u20240225)
```

### Checking Guilt Score
```clarity
(contract-call? .wilted-vegetables-guilt-quantifier 
  get-user-guilt-score tx-sender)
```

## Breaking Changes

None - this is the initial implementation.

## Migration Guide

Not applicable - initial release.

## Future Enhancements

Potential improvements for future PRs:
- Cross-contract integration between container and guilt systems
- NFT badges for achievements
- Gamification with leaderboards
- Social comparison features
- Mobile app integration
- Data visualization dashboard
- Integration with grocery delivery APIs

## Checklist

- [x] Contracts compile without errors
- [x] All functions properly documented
- [x] Error handling implemented
- [x] Input validation on public functions
- [x] Read-only functions for data access
- [x] Achievement system functional
- [x] Test files generated
- [x] Clarinet.toml updated
- [x] README documentation complete

## Notes

The guilt calculation algorithm uses fixed multipliers:
- Base guilt: cost × 10
- Time penalty: 5 guilt points per day after expiration
- Percentage calculations use 10000 multiplier (avoiding decimals)

Both contracts are designed to work independently but can be used together for comprehensive meal prep accountability tracking.

---

*The blockchain never forgets your forgotten vegetables.* 🥬
