# DecentralGov

DecentralGov is a comprehensive DAO governance platform for protocol upgrades and treasury management built on the Stacks blockchain using Clarity smart contracts.

## Overview

This decentralized governance system enables communities to create proposals, vote on decisions, manage treasury funds, and execute protocol upgrades through a transparent and democratic process. The platform implements a token-based voting system with delegation capabilities and quorum requirements.

## Features

- **Proposal Creation**: Submit governance proposals for treasury spending, protocol upgrades, and parameter changes
- **Token-Based Voting**: Voting power proportional to governance token holdings
- **Quorum Requirements**: 50% quorum threshold ensures sufficient participation
- **Voting Delegation**: Delegate voting power to trusted representatives
- **Treasury Management**: Secure fund management with proposal-based spending
- **Multiple Proposal Types**: Support for treasury, upgrade, and parameter proposals
- **Time-Limited Voting**: 1-week voting periods for all proposals
- **Execution Framework**: Automatic execution of passed proposals

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Voting Period**: 1,008 blocks (~1 week)
- **Minimum Proposal Threshold**: 1,000 governance tokens
- **Quorum Requirement**: 5,000 basis points (50%)
- **Initial Token Supply**: 1,000,000 governance tokens

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (v16 or higher)
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd DecentralGov
```

2. Navigate to the contract directory:
```bash
cd DecentralGov_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify installation:
```bash
clarinet check
```

## Usage Examples

### Creating a Proposal

```clarity
;; Create a treasury proposal to fund a project
(contract-call? .DecentralGov create-proposal
    u"Community Development Fund"
    u"Allocate 10,000 STX for community development initiatives"
    "treasury"
    none
    none
    (some u10000)
    (some 'SP1234567890ABCDEF1234567890ABCDEF12345678)
)
```

### Voting on a Proposal

```clarity
;; Vote in favor of proposal #1
(contract-call? .DecentralGov vote u1 true)

;; Vote against proposal #1
(contract-call? .DecentralGov vote u1 false)
```

### Adding Funds to Treasury

```clarity
;; Add 5,000 STX to the treasury
(contract-call? .DecentralGov add-to-treasury u5000)
```

### Executing a Proposal

```clarity
;; Execute proposal #1 after voting period ends
(contract-call? .DecentralGov execute-proposal u1)
```

## Contract Functions

### Public Functions

#### `mint-governance-tokens(recipient: principal, amount: uint)`
Mint governance tokens to a recipient (contract owner only).

#### `create-proposal(...)`
Create a new governance proposal with the following parameters:
- `title`: Proposal title (max 100 characters)
- `description`: Detailed description (max 500 characters)
- `proposal-type`: Type of proposal ("treasury", "upgrade", "parameter")
- `target-contract`: Target contract for upgrades (optional)
- `function-name`: Function to call for upgrades (optional)
- `amount`: Amount for treasury proposals (optional)
- `recipient`: Recipient for treasury proposals (optional)

#### `vote(proposal-id: uint, vote-for: bool)`
Cast a vote on an active proposal.

#### `execute-proposal(proposal-id: uint)`
Execute a proposal that has passed voting requirements.

#### `delegate-votes(delegate: principal)`
Delegate voting power to another address.

#### `add-to-treasury(amount: uint)`
Add STX to the treasury.

### Read-Only Functions

#### `get-proposal(proposal-id: uint)`
Retrieve proposal details by ID.

#### `get-balance(user: principal)`
Get governance token balance for a user.

#### `get-voting-power(user: principal)`
Get voting power for a user (including delegated votes).

#### `get-treasury-balance()`
Get current treasury balance.

#### `get-total-supply()`
Get total governance token supply.

#### `has-voted(proposal-id: uint, user: principal)`
Check if a user has voted on a proposal.

#### `get-user-vote(proposal-id: uint, user: principal)`
Get a user's vote details for a proposal.

#### `get-proposal-count()`
Get the current proposal counter.

## Deployment Guide

### Local Development

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contracts
```

3. Test contract functions:
```clarity
::get_contracts
(contract-call? .DecentralGov get-treasury-balance)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

## Security Notes

### Governance Token Security
- Only the contract owner can mint initial governance tokens
- Consider implementing a fair distribution mechanism for production use
- Tokens represent voting power and should be distributed thoughtfully

### Proposal Security
- Minimum threshold prevents spam proposals (1,000 tokens required)
- Time-locked voting prevents rush decisions (1-week voting period)
- Quorum requirements ensure adequate participation (50% minimum)

### Treasury Security
- Funds are held by the contract and can only be released through governance
- All treasury operations require successful proposal execution
- Consider implementing additional multi-sig requirements for large amounts

### Voting Security
- One vote per address per proposal prevents double voting
- Voting power is snapshot at time of vote
- Delegation system allows for representative democracy

### Known Limitations
- Vote delegation aggregation is simplified in current implementation
- Upgrade proposal execution is placeholder and needs custom implementation
- No slashing mechanism for malicious proposals

### Best Practices
- Always test proposals thoroughly before mainnet deployment
- Consider implementing proposal categories with different thresholds
- Implement comprehensive monitoring for treasury operations
- Regular security audits recommended for production deployments

## Error Codes

- `u100`: Unauthorized operation
- `u101`: Proposal not found
- `u102`: Proposal expired
- `u103`: Proposal not active
- `u104`: User already voted
- `u105`: Insufficient balance
- `u106`: Invalid amount
- `u107`: Proposal not passed
- `u108`: Proposal already executed

## Contributing

Contributions are welcome! Please ensure all changes include appropriate tests and documentation updates.

## License

This project is provided as-is for educational and development purposes. Please conduct thorough security audits before using in production environments.