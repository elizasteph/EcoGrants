# EcoGrants

Environmental grant allocation protocol for eco-project financing with multi-stage proposal review, impact measurement oracles, and transparent fund disbursement mechanics.

## Overview

EcoGrants is a decentralized smart contract system built on the Stacks blockchain using Clarity. It enables transparent and accountable funding of environmental projects through a structured proposal lifecycle, community-driven review process, and milestone-based fund disbursement verified by trusted oracles.

## Features

### Multi-Stage Proposal Lifecycle
- **Draft Stage**: Project creators submit proposals with funding requirements and milestone definitions
- **Review Stage**: Registered reviewers evaluate proposal quality and feasibility
- **Voting Stage**: Reviewers vote to approve or reject proposals within a defined voting period
- **Approved Stage**: Funded proposals with active milestone tracking
- **Completed Stage**: All milestones verified and funds fully disbursed

### Impact Measurement Oracles
- Trusted oracle network for independent milestone verification
- Impact scoring system (0-100) for measuring environmental outcomes
- Oracle activity tracking with verification history
- Only verified milestones can trigger fund disbursement

### Transparent Fund Disbursement
- Treasury-based funding model with on-chain balance tracking
- Milestone-based fund release preventing upfront capital risk
- Automatic stage progression upon project completion
- Full audit trail of all disbursements

### Governance System
- Reviewer registry with activity metrics
- Minimum approval vote threshold (3 votes required)
- Time-limited voting periods (~1 day / 144 blocks)
- One vote per reviewer per proposal
- Owner-controlled reviewer and oracle management

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Voting Period | 144 blocks (~1 day) |
| Minimum Approval Votes | 3 |
| Impact Score Range | 0-100 |

### Proposal Stages

| Stage ID | Name | Description |
|----------|------|-------------|
| 0 | Draft | Initial proposal creation and milestone definition |
| 1 | Review | Under reviewer evaluation |
| 2 | Voting | Active voting period |
| 3 | Approved | Proposal approved, milestones in progress |
| 4 | Rejected | Proposal rejected by voters |
| 5 | Completed | All milestones verified and funded |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u102 | ERR-INVALID-STAGE | Operation not allowed in current stage |
| u103 | ERR-ALREADY-VOTED | Voter has already cast vote |
| u104 | ERR-VOTING-CLOSED | Voting period has ended |
| u105 | ERR-INSUFFICIENT-FUNDS | Treasury lacks required funds |
| u106 | ERR-INVALID-AMOUNT | Amount must be greater than zero |
| u107 | ERR-MILESTONE-NOT-FOUND | Milestone ID does not exist |
| u108 | ERR-ORACLE-NOT-AUTHORIZED | Caller is not a registered oracle |
| u109 | ERR-MILESTONE-NOT-VERIFIED | Milestone not yet verified by oracle |
| u110 | ERR-ALREADY-DISBURSED | Funds already disbursed for milestone |
| u111 | ERR-REVIEWER-NOT-FOUND | Reviewer not in registry |
| u112 | ERR-ALREADY-REVIEWER | Reviewer already registered |
| u113 | ERR-PROPOSAL-EXISTS | Proposal already exists |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/docs/cli) - For deployment (optional)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/EcoGrants.git
cd EcoGrants
```

2. Navigate to the contract directory:
```bash
cd EcoGrants_contract
```

3. Install dependencies and check the contract:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

5. Launch local development console:
```bash
clarinet console
```

## Usage Examples

### Creating a Proposal

```clarity
;; Create a new eco-project proposal
(contract-call? .EcoGrants create-proposal
    "Reforestation Initiative"
    "Plant 10,000 native trees in degraded wetlands to restore ecosystem services and carbon sequestration capacity."
    u1000000000 ;; 1000 STX in microSTX
    u3           ;; 3 milestones
)
;; Returns: (ok u1) - proposal ID
```

### Adding Milestones

```clarity
;; Add milestones to your proposal (must be done in draft stage)
(contract-call? .EcoGrants add-milestone
    u1           ;; proposal-id
    u1           ;; milestone-id
    "Site preparation and seedling procurement"
    u300000000   ;; 300 STX
)

(contract-call? .EcoGrants add-milestone
    u1
    u2
    "Plant 5,000 trees in Phase 1 area"
    u400000000
)

(contract-call? .EcoGrants add-milestone
    u1
    u3
    "Complete planting and establish monitoring system"
    u300000000
)
```

### Submitting for Review

```clarity
;; Submit proposal for reviewer evaluation
(contract-call? .EcoGrants submit-for-review u1)
```

### Reviewer Actions

```clarity
;; Reviewer advances proposal to voting (requires reviewer status)
(contract-call? .EcoGrants advance-to-voting u1)

;; Cast vote on proposal
(contract-call? .EcoGrants vote-on-proposal u1 true) ;; true = approve
```

### Finalizing Voting

```clarity
;; After voting period ends, finalize the outcome
(contract-call? .EcoGrants finalize-voting u1)
```

### Oracle Verification

```clarity
;; Oracle verifies milestone completion with impact score
(contract-call? .EcoGrants verify-milestone
    u1   ;; proposal-id
    u1   ;; milestone-id
    u85  ;; impact score (0-100)
)
```

### Fund Disbursement

```clarity
;; Disburse funds for verified milestone
(contract-call? .EcoGrants disburse-milestone-funds u1 u1)
;; Returns: (ok u300000000) - amount disbursed
```

### Query Functions

```clarity
;; Get proposal details
(contract-call? .EcoGrants get-proposal u1)

;; Get milestone information
(contract-call? .EcoGrants get-milestone u1 u1)

;; Check treasury balance
(contract-call? .EcoGrants get-treasury-balance)

;; Get total number of proposals
(contract-call? .EcoGrants get-total-proposals)

;; Check if address is a reviewer
(contract-call? .EcoGrants check-is-reviewer 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get stage name from stage ID
(contract-call? .EcoGrants get-stage-name u3)
;; Returns: "approved"
```

## Contract Functions Documentation

### Administrative Functions

| Function | Access | Description |
|----------|--------|-------------|
| `transfer-ownership (new-owner principal)` | Owner only | Transfer contract ownership to new principal |
| `add-reviewer (reviewer principal)` | Owner only | Register new proposal reviewer |
| `remove-reviewer (reviewer principal)` | Owner only | Remove reviewer from registry |
| `add-oracle (oracle principal)` | Owner only | Register new verification oracle |
| `remove-oracle (oracle principal)` | Owner only | Remove oracle from registry |

### Treasury Functions

| Function | Access | Description |
|----------|--------|-------------|
| `deposit-to-treasury (amount uint)` | Public | Deposit STX to fund grant treasury |

### Proposal Functions

| Function | Access | Description |
|----------|--------|-------------|
| `create-proposal (title, description, funding-amount, total-milestones)` | Public | Create new grant proposal |
| `add-milestone (proposal-id, milestone-id, description, amount)` | Creator only | Define milestone for proposal |
| `submit-for-review (proposal-id)` | Creator only | Submit draft proposal for review |
| `advance-to-voting (proposal-id)` | Reviewers only | Move reviewed proposal to voting |
| `vote-on-proposal (proposal-id, approve)` | Reviewers only | Cast approval/rejection vote |
| `finalize-voting (proposal-id)` | Public | Conclude voting and set outcome |

### Impact and Disbursement Functions

| Function | Access | Description |
|----------|--------|-------------|
| `verify-milestone (proposal-id, milestone-id, impact-score)` | Oracles only | Verify milestone with impact assessment |
| `disburse-milestone-funds (proposal-id, milestone-id)` | Public | Release funds for verified milestone |

### Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-proposal (proposal-id)` | Proposal data | Full proposal details |
| `get-milestone (proposal-id, milestone-id)` | Milestone data | Milestone details |
| `get-reviewer (reviewer)` | Reviewer data | Reviewer status and stats |
| `get-oracle (oracle)` | Oracle data | Oracle status and stats |
| `get-vote (proposal-id, voter)` | Vote data | Individual vote record |
| `get-treasury-balance` | uint | Current treasury balance |
| `get-total-proposals` | uint | Total proposal count |
| `get-contract-owner` | principal | Current owner address |
| `check-is-reviewer (account)` | bool | Verify reviewer status |
| `check-is-oracle (account)` | bool | Verify oracle status |
| `get-stage-name (stage)` | string | Human-readable stage name |

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks wallet with testnet STX

2. Update `Clarinet.toml` with deployment settings:
```toml
[project]
name = "EcoGrants"

[[project.requirements]]
contract_id = "SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE.sip-010-trait-ft-standard"
```

3. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review and apply deployment:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment Setup

After deployment, the contract owner should:

1. Add initial reviewers:
```clarity
(contract-call? .EcoGrants add-reviewer 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

2. Add verification oracles:
```clarity
(contract-call? .EcoGrants add-oracle 'SP3DX3H4FEYZJZ586MFBS25ZW3HZDMEW92260R2PR)
```

3. Fund the treasury:
```clarity
(contract-call? .EcoGrants deposit-to-treasury u10000000000) ;; 10,000 STX
```

## Security Notes

### Access Control
- Administrative functions are restricted to the contract owner
- Only registered reviewers can advance proposals and vote
- Only registered oracles can verify milestone completion
- Proposal creators can only modify their own proposals during draft stage

### Fund Safety
- Funds are held in the contract treasury until milestone verification
- Disbursement requires oracle verification preventing premature fund release
- Double-disbursement protection via `disbursed` flag on milestones
- Treasury balance checked before approval and disbursement

### Voting Integrity
- One vote per reviewer per proposal enforced at contract level
- Time-locked voting periods prevent manipulation
- Minimum approval threshold requires consensus
- Votes are immutable once cast

### Recommendations
- Conduct thorough security audit before mainnet deployment
- Implement multi-sig for contract ownership in production
- Establish oracle selection criteria and rotation policies
- Monitor treasury balance and set funding alerts
- Consider implementing proposal deposit requirements to prevent spam
- Regularly review and rotate reviewer/oracle registries

### Known Limitations
- Voting period is fixed at 144 blocks (not configurable)
- Minimum approval votes threshold is hardcoded
- No proposal amendment mechanism after submission
- No delegation or weighted voting system
- Milestones cannot be modified after creation

## Project Structure

```
EcoGrants/
├── README.md
├── .gitignore
└── EcoGrants_contract/
    └── contracts/
        └── EcoGrants.clar
```

## License

This project is open source. See LICENSE file for details.

## Contributing

Contributions are welcome. Please submit pull requests with:
- Clear description of changes
- Updated tests for new functionality
- Documentation updates as needed

## Support

For questions and support, please open an issue in the repository.
