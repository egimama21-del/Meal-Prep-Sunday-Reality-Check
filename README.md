# Meal Prep Sunday Reality Check

## Overview

The Meal Prep Sunday Reality Check is a blockchain-based accountability system that brings transparency to the eternal struggle between ambitious meal prep intentions and the convenience of takeout. This smart contract suite tracks the lifecycle of meal preparation efforts, quantifying the gap between Pinterest-perfect plans and reality.

## Project Description

Every Sunday, millions of people stock up on fresh ingredients with grand plans for homemade meals throughout the week. By Wednesday, those same vegetables are wilting in the produce drawer while delivery apps light up with notifications. This project creates an immutable, verifiable record of these patterns through two specialized smart contracts.

The system compares ambitious meal prep plans with actual takeout receipts, providing a guilt quantifier that measures both the financial and emotional cost of forgotten produce drawer contents. It's part accountability tool, part therapy session, and entirely on-chain.

## Smart Contracts

### 1. containers-bought-vs-containers-used-ratio

This contract tracks the Pinterest-to-DoorDash conversion rate by monitoring:
- Number of meal prep containers purchased
- Number of containers actually used
- Container usage patterns over time
- Weekly conversion ratios
- Historical tracking for pattern analysis

**Key Features:**
- Register container purchases with quantities and dates
- Log actual container usage events
- Calculate conversion ratios automatically
- Generate usage statistics and trends
- Prevent double-counting and gaming the system

### 2. wilted-vegetables-guilt-quantifier

This contract calculates the emotional cost of forgotten produce drawer contents by tracking:
- Vegetable purchases with costs and expiration dates
- Actual usage of purchased produce
- Waste calculations in both dollars and guilt points
- Cumulative guilt scores over time
- Redemption opportunities through successful meal prep

**Key Features:**
- Record produce purchases with metadata
- Log successful vegetable usage
- Auto-calculate waste based on expiration
- Emotional guilt scoring algorithm
- Weekly and monthly guilt summaries
- Achievement system for guilt-free weeks

## Technical Architecture

### Data Structures

The contracts utilize Clarity's native data structures including:
- Data maps for storing user records
- Data variables for global statistics
- Lists for tracking historical data
- Tuples for complex data relationships

### Security Features

- Principal-based authentication ensures users can only modify their own records
- Read-only functions provide transparent data access
- Input validation prevents invalid data entry
- Integer overflow protection on calculations
- Immutable historical records

### Calculation Methods

**Container Conversion Ratio:**
```
conversion_ratio = (containers_used / containers_bought) * 100
```

**Guilt Score Algorithm:**
```
guilt_points = (wasted_dollars * guilt_multiplier) + (days_wasted * time_penalty)
```

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for testnet/mainnet deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/egimama21-del/Meal-Prep-Sunday-Reality-Check.git

# Navigate to project directory
cd Meal-Prep-Sunday-Reality-Check

# Install dependencies
npm install

# Run tests
clarinet test

# Check contracts
clarinet check
```

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Run Clarinet console
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

## Usage Examples

### Recording Container Purchases

```clarity
(contract-call? .containers-bought-vs-containers-used-ratio 
  record-container-purchase u10 u20240218)
```

### Logging Container Usage

```clarity
(contract-call? .containers-bought-vs-containers-used-ratio 
  log-container-usage u5 u20240220)
```

### Tracking Vegetable Purchases

```clarity
(contract-call? .wilted-vegetables-guilt-quantifier 
  record-produce-purchase 
  "spinach" 
  u350 
  u20240218 
  u20240225)
```

### Checking Your Guilt Score

```clarity
(contract-call? .wilted-vegetables-guilt-quantifier 
  get-user-guilt-score tx-sender)
```

## Contract Interactions

Both contracts are designed to work independently but can be used together for comprehensive meal prep accountability. Users can:

1. Start the week by logging container purchases and produce hauls
2. Throughout the week, record actual usage events
3. End of week, review conversion ratios and guilt scores
4. Track patterns over months to identify improvement or decline
5. Share anonymous statistics with the community

## Testing Strategy

The project includes comprehensive test coverage for:
- Basic CRUD operations
- Calculation accuracy
- Edge cases and boundary conditions
- Authorization and security
- Data integrity over time

Run tests with:
```bash
clarinet test
```

## Deployment

### Testnet Deployment

```bash
clarinet deploy --testnet
```

### Mainnet Deployment

```bash
clarinet deploy --mainnet
```

## Contributing

Contributions are welcome! Please feel free to submit pull requests with:
- Bug fixes
- Feature enhancements
- Documentation improvements
- Test coverage expansion
- UI/UX for frontend interfaces

## Roadmap

- [ ] Mobile app integration
- [ ] Social comparison features
- [ ] NFT badges for guilt-free streaks
- [ ] Integration with grocery delivery APIs
- [ ] Gamification elements
- [ ] Community challenges
- [ ] Data visualization dashboard

## License

MIT License - feel free to use this project for your own meal prep reality checks.

## Acknowledgments

- Inspired by every wilted lettuce leaf and unused meal prep container
- Built with Clarity and Clarinet
- Powered by the Stacks blockchain
- Dedicated to everyone who's ever ordered pizza while staring at a fridge full of ingredients

## Contact

For questions, issues, or meal prep confessions:
- GitHub Issues: [Project Issues](https://github.com/egimama21-del/Meal-Prep-Sunday-Reality-Check/issues)
- Email: egimama21@gmail.com

---

*Remember: The first step to solving a problem is admitting you have one. Let the blockchain be your witness.*
