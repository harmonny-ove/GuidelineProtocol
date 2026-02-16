# GuidelineProtocol

Institutional regulation voting platform enabling transparent guideline adoption and determination implementation through stakeholder participation and escrow mechanics.

## Overview

GuidelineProtocol is a decentralized governance smart contract built on the Stacks blockchain using Clarity. It provides a transparent framework for institutional stakeholders to propose, vote on, and implement regulatory guidelines with built-in escrow mechanics to ensure accountability and commitment.

## Features

- **Stakeholder Management**: Register and manage authorized participants in the voting process
- **Guideline Proposals**: Submit regulatory guidelines with escrow commitment
- **Transparent Voting**: Time-bound voting periods with weighted vote support
- **Escrow Mechanics**: Lock funds during proposal lifecycle to ensure proposer commitment
- **Status Tracking**: Full lifecycle tracking from proposal to implementation
- **Configurable Parameters**: Adjustable voting periods and approval thresholds
- **Vote Finalization**: Automated approval/rejection based on configurable thresholds
- **Implementation Tracking**: Mark and track implemented guidelines

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity
- **Token**: STX (for escrow)

### Contract Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `min-voting-period` | 144 blocks | Minimum voting duration (~1 day with 10-min blocks) |
| `min-approval-threshold` | 5000 basis points | 50% approval required (100 basis points = 1%) |

### Guideline Status Values

| Status | Value | Description |
|--------|-------|-------------|
| `status-proposed` | u1 | Initial proposal state |
| `status-voting` | u2 | Active voting period |
| `status-approved` | u3 | Approved by vote |
| `status-rejected` | u4 | Rejected by vote |
| `status-implemented` | u5 | Successfully implemented |

### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| `err-owner-only` | u100 | Action requires contract owner |
| `err-not-found` | u101 | Guideline not found |
| `err-already-exists` | u102 | Resource already exists |
| `err-unauthorized` | u103 | Caller not authorized |
| `err-invalid-status` | u104 | Invalid guideline status |
| `err-already-voted` | u105 | Voter has already cast vote |
| `err-voting-closed` | u106 | Voting period has ended |
| `err-insufficient-funds` | u107 | Insufficient funds for operation |
| `err-invalid-amount` | u108 | Invalid amount provided |
| `err-voting-active` | u109 | Voting still in progress |
| `err-not-approved` | u110 | Guideline not approved |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GuidelineProtocol
```

2. Navigate to the contract directory:
```bash
cd GuidelineProtocol_contract
```

3. Install dependencies:
```bash
npm install
```

4. Initialize Clarinet (if not already configured):
```bash
clarinet integrate
```

## Usage Examples

### Stakeholder Management

#### Register a Stakeholder
```clarity
(contract-call? .GuidelineProtocol register-stakeholder 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Check Stakeholder Status
```clarity
(contract-call? .GuidelineProtocol is-stakeholder 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Remove a Stakeholder
```clarity
(contract-call? .GuidelineProtocol remove-stakeholder 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Guideline Lifecycle

#### 1. Propose a Guideline
```clarity
(contract-call? .GuidelineProtocol propose-guideline
    "Data Privacy Framework"
    u"Comprehensive data privacy guidelines for institutional handling of customer information"
    u288  ;; voting duration (2 days in blocks)
    u1000000  ;; escrow amount in microSTX
    u1440  ;; implementation deadline (10 days in blocks)
)
```

#### 2. Start Voting Period
```clarity
(contract-call? .GuidelineProtocol start-voting
    u1  ;; guideline-id
    u288  ;; voting duration in blocks
)
```

#### 3. Cast Votes
```clarity
;; Vote YES with weight of 100
(contract-call? .GuidelineProtocol cast-vote
    u1  ;; guideline-id
    true  ;; vote-yes
    u100  ;; vote-weight
)

;; Vote NO with weight of 50
(contract-call? .GuidelineProtocol cast-vote
    u1  ;; guideline-id
    false  ;; vote-yes (false = NO)
    u50  ;; vote-weight
)
```

#### 4. Finalize Voting
```clarity
(contract-call? .GuidelineProtocol finalize-voting u1)
```

#### 5. Implement Guideline
```clarity
(contract-call? .GuidelineProtocol implement-guideline u1)
```

#### 6. Release Escrow
```clarity
(contract-call? .GuidelineProtocol release-escrow u1)
```

### Read-Only Queries

#### Get Guideline Details
```clarity
(contract-call? .GuidelineProtocol get-guideline u1)
```

#### Get Vote Information
```clarity
(contract-call? .GuidelineProtocol get-vote
    u1  ;; guideline-id
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; voter principal
)
```

#### Get Voting Results
```clarity
(contract-call? .GuidelineProtocol get-voting-result u1)
```

#### Get Guideline Count
```clarity
(contract-call? .GuidelineProtocol get-guideline-count)
```

#### Get Escrow Status
```clarity
(contract-call? .GuidelineProtocol get-escrow-status u1)
```

## Contract Functions Documentation

### Public Functions

#### Stakeholder Management

**`register-stakeholder`**
- **Parameters**: `stakeholder` (principal)
- **Access**: Contract owner only
- **Description**: Registers a new stakeholder eligible to propose and vote
- **Returns**: `(ok bool)`

**`remove-stakeholder`**
- **Parameters**: `stakeholder` (principal)
- **Access**: Contract owner only
- **Description**: Removes stakeholder status from an account
- **Returns**: `(ok bool)`

#### Guideline Operations

**`propose-guideline`**
- **Parameters**:
  - `title` (string-ascii 256): Guideline title
  - `description` (string-utf8 1024): Detailed description
  - `voting-duration` (uint): Duration in blocks
  - `escrow-amount` (uint): STX to lock as commitment
  - `implementation-deadline` (uint): Deadline in blocks
- **Access**: Registered stakeholders only
- **Description**: Creates a new guideline proposal with escrow
- **Returns**: `(ok uint)` - guideline ID

**`start-voting`**
- **Parameters**:
  - `guideline-id` (uint): ID of guideline
  - `voting-duration` (uint): Duration in blocks
- **Access**: Contract owner only
- **Description**: Initiates voting period for a proposed guideline
- **Returns**: `(ok bool)`

**`cast-vote`**
- **Parameters**:
  - `guideline-id` (uint): ID of guideline
  - `vote-yes` (bool): true for YES, false for NO
  - `vote-weight` (uint): Weight of the vote
- **Access**: Registered stakeholders only
- **Description**: Records a weighted vote for a guideline
- **Returns**: `(ok bool)`

**`finalize-voting`**
- **Parameters**: `guideline-id` (uint)
- **Access**: Contract owner only
- **Description**: Closes voting and determines approval status
- **Returns**: `(ok bool)`

**`implement-guideline`**
- **Parameters**: `guideline-id` (uint)
- **Access**: Contract owner only
- **Description**: Marks an approved guideline as implemented
- **Returns**: `(ok bool)`

**`release-escrow`**
- **Parameters**: `guideline-id` (uint)
- **Access**: Contract owner only
- **Description**: Returns locked STX to proposer after implementation
- **Returns**: `(ok bool)`

#### Configuration

**`set-min-voting-period`**
- **Parameters**: `new-period` (uint)
- **Access**: Contract owner only
- **Description**: Updates minimum voting duration
- **Returns**: `(ok bool)`

**`set-min-approval-threshold`**
- **Parameters**: `new-threshold` (uint)
- **Access**: Contract owner only
- **Description**: Updates approval threshold (max 10000 basis points)
- **Returns**: `(ok bool)`

### Read-Only Functions

**`is-stakeholder`**
- **Parameters**: `account` (principal)
- **Returns**: `bool` - stakeholder status

**`get-guideline`**
- **Parameters**: `guideline-id` (uint)
- **Returns**: `(optional guideline-data)`

**`get-vote`**
- **Parameters**: `guideline-id` (uint), `voter` (principal)
- **Returns**: `(optional vote-data)`

**`get-guideline-count`**
- **Returns**: `(ok uint)` - total number of guidelines

**`get-escrow-status`**
- **Parameters**: `guideline-id` (uint)
- **Returns**: `(optional escrow-data)`

**`get-voting-result`**
- **Parameters**: `guideline-id` (uint)
- **Returns**: `(ok voting-result-data)` with yes/no votes, totals, and approval rate

**`get-min-voting-period`**
- **Returns**: `(ok uint)` - current minimum voting period

**`get-min-approval-threshold`**
- **Returns**: `(ok uint)` - current approval threshold in basis points

## Deployment Guide

### Local Testing with Clarinet

1. Check contract syntax:
```bash
clarinet check
```

2. Run unit tests:
```bash
clarinet test
```

3. Launch console for interactive testing:
```bash
clarinet console
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify contract on testnet explorer:
```
https://explorer.stacks.co/txid/<transaction-id>?chain=testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Update configuration for mainnet in `Clarinet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Initialize contract:
   - Register initial stakeholders
   - Configure voting parameters if needed

## Security Notes

### Access Control

- **Contract Owner Privileges**: The contract owner has elevated permissions including:
  - Starting voting periods
  - Finalizing votes
  - Implementing guidelines
  - Managing stakeholder registry
  - Configuring system parameters
  - Releasing escrow funds

- **Stakeholder Requirements**: Only registered stakeholders can:
  - Propose guidelines
  - Cast votes

### Escrow Mechanics

- Proposers must lock STX when creating guidelines
- Escrow is held by the contract until implementation
- Funds are only released after guideline implementation
- Cannot release escrow for non-implemented guidelines

### Voting Integrity

- One vote per stakeholder per guideline
- Votes cannot be changed once cast
- Voting only allowed during active voting period
- Vote finalization only after voting period ends
- Approval calculated using basis points for precision

### Best Practices

1. **Stakeholder Management**:
   - Regularly audit stakeholder registry
   - Remove inactive or unauthorized stakeholders promptly

2. **Proposal Review**:
   - Review proposals before starting voting periods
   - Ensure adequate voting duration for stakeholder participation

3. **Escrow Amounts**:
   - Set meaningful escrow amounts to ensure commitment
   - Consider guideline complexity when determining amounts

4. **Implementation Tracking**:
   - Document implementation progress off-chain
   - Only mark as implemented when fully executed

5. **Parameter Configuration**:
   - Set approval thresholds appropriate for your organization
   - Adjust voting periods based on stakeholder availability

### Known Limitations

- Vote weights are self-declared (consider implementing verification)
- No vote delegation mechanism
- Escrow is all-or-nothing (no partial releases)
- No proposal cancellation mechanism
- Contract owner is set at deployment and cannot be changed

## Data Structures

### Guideline
```clarity
{
    proposer: principal,
    title: (string-ascii 256),
    description: (string-utf8 1024),
    status: uint,
    created-at: uint,
    voting-start: uint,
    voting-end: uint,
    yes-votes: uint,
    no-votes: uint,
    escrow-amount: uint,
    implementation-deadline: uint
}
```

### Vote
```clarity
{
    vote: bool,
    weight: uint,
    voted-at: uint
}
```

### Escrow
```clarity
{
    total-locked: uint,
    released: bool
}
```

## Contributing

Contributions are welcome. Please ensure:
- Code follows Clarity best practices
- All tests pass
- Documentation is updated
- Security implications are considered

## License

This project is provided as-is for institutional governance use cases.

## Support

For questions, issues, or feature requests, please open an issue in the project repository.
