# eco-bundle

A Clarity smart contract for creating and managing diversified carbon credit portfolios on the Stacks blockchain. The eco-bundle contract enables users to register carbon offset projects, create diversified bundles of credits from multiple project types, and trade or retire carbon credits in a transparent and decentralized manner.

## Overview

eco-bundle provides a comprehensive system for carbon credit portfolio management, supporting multiple offset project types including reforestation, renewable energy, ocean conservation, soil carbon sequestration, and direct air capture. The contract implements a fungible token standard to represent bundled carbon credits, enabling efficient trading and retirement of offsets.

## Features

- **Multi-Project Support**: Register carbon offset projects across five categories (reforestation, renewable energy, ocean conservation, soil carbon, direct air capture)
- **Portfolio Bundling**: Create diversified carbon credit portfolios by combining credits from multiple projects
- **Fungible Token Standard**: Carbon credits are represented as fungible tokens for seamless transferability
- **Credit Retirement**: Burn carbon credits to represent actual carbon offset usage
- **Decentralized Ownership**: Project owners maintain control over their registered projects
- **Transparent Allocation**: Track project allocations and percentages within each bundle
- **Balance Tracking**: Monitor user balances per bundle and overall token holdings
- **Project Management**: Update credit availability and deactivate projects as needed

## Technical Specifications

**Blockchain**: Stacks
**Language**: Clarity
**Contract Version**: 1.0.0
**Clarity Version**: 3
**Epoch**: latest

### Project Types

The contract supports the following carbon offset project categories:

1. **Reforestation** (ID: 1) - Tree planting and forest restoration projects
2. **Renewable Energy** (ID: 2) - Solar, wind, and other clean energy initiatives
3. **Ocean Conservation** (ID: 3) - Marine ecosystem protection and blue carbon projects
4. **Soil Carbon** (ID: 4) - Regenerative agriculture and soil carbon sequestration
5. **Direct Air Capture** (ID: 5) - Technology-based carbon removal solutions

### Token

**Fungible Token**: `carbon-bundle-token`
Represents bundled carbon credits that can be transferred, traded, or retired (burned).

### Data Structures

#### Projects Map
Stores registered carbon offset projects with the following attributes:
- `name`: Project name (max 50 characters)
- `project-type`: Category identifier (1-5)
- `credits-available`: Number of credits available for bundling
- `price-per-credit`: Price per individual credit
- `active`: Project status (active/inactive)
- `registry-id`: External registry identifier (max 100 characters)
- `owner`: Principal address of project owner

#### Bundles Map
Stores carbon credit portfolio bundles with:
- `name`: Bundle name (max 50 characters)
- `creator`: Principal address of bundle creator
- `total-credits`: Total credits in the bundle
- `created-at`: Block height at creation time
- `active`: Bundle status

#### Bundle Allocations Map
Tracks project distribution within bundles:
- `credits-allocated`: Number of credits from specific project
- `percentage`: Allocation percentage (basis points, max 10000)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Stacks CLI](https://docs.stacks.co/docs/cli) - For deployment and interaction
- Node.js and npm (for optional testing utilities)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd eco-bundle
```

2. Navigate to the contract directory:
```bash
cd eco-bundle_contract
```

3. Install dependencies (if using npm):
```bash
npm install
```

4. Verify the contract:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Registering a Carbon Offset Project

Register a new reforestation project:

```clarity
(contract-call? .eco-bundle register-project
    "Amazon Rainforest Protection"
    u1  ;; project-type-reforestation
    u10000  ;; 10,000 credits available
    u100  ;; 100 microSTX per credit
    "REG-ARG-2024-001"  ;; registry ID
)
```

### Creating a Diversified Bundle

Create a portfolio with credits from multiple projects:

```clarity
(contract-call? .eco-bundle create-bundle
    "Eco-Diverse Portfolio A"
    (list u1 u2 u3)  ;; project IDs
    (list u3000 u4000 u3000)  ;; credit amounts (30%, 40%, 30%)
)
```

### Purchasing Bundle Credits

Purchase credits from an existing bundle:

```clarity
(contract-call? .eco-bundle purchase-bundle-credits
    u1  ;; bundle ID
    u100  ;; amount of credits
)
```

### Transferring Credits

Transfer bundle credits to another user:

```clarity
(contract-call? .eco-bundle transfer-bundle-credits
    u1  ;; bundle ID
    u50  ;; amount
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
)
```

### Retiring Credits

Burn carbon credits to represent offset usage:

```clarity
(contract-call? .eco-bundle retire-credits
    u1  ;; bundle ID
    u25  ;; amount to retire
)
```

### Querying Data

Get project details:
```clarity
(contract-call? .eco-bundle get-project u1)
```

Get bundle information:
```clarity
(contract-call? .eco-bundle get-bundle u1)
```

Check user balance for a specific bundle:
```clarity
(contract-call? .eco-bundle get-user-bundle-balance
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u1
)
```

Get total token balance:
```clarity
(contract-call? .eco-bundle get-token-balance
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
)
```

## Contract Functions Documentation

### Public Functions

#### register-project
```clarity
(define-public (register-project
    (name (string-ascii 50))
    (project-type uint)
    (credits-available uint)
    (price-per-credit uint)
    (registry-id (string-ascii 100)))
)
```
Registers a new carbon offset project. The caller becomes the project owner.

**Parameters**:
- `name`: Project name
- `project-type`: Type identifier (1-5)
- `credits-available`: Initial credit supply
- `price-per-credit`: Price per credit in microSTX
- `registry-id`: External registry identifier

**Returns**: Project ID (uint)

**Errors**:
- `err-invalid-amount`: Invalid credit amount or price
- `err-not-found`: Invalid project type

---

#### create-bundle
```clarity
(define-public (create-bundle
    (name (string-ascii 50))
    (project-ids (list 10 uint))
    (credit-amounts (list 10 uint)))
)
```
Creates a diversified carbon credit bundle from multiple projects.

**Parameters**:
- `name`: Bundle name
- `project-ids`: List of up to 10 project IDs
- `credit-amounts`: Corresponding credit amounts from each project

**Returns**: Bundle ID (uint)

**Errors**:
- `err-invalid-amount`: Invalid total credits
- `err-invalid-allocation`: Mismatched list lengths
- `err-not-found`: Project not found
- `err-project-inactive`: Project is inactive
- `err-insufficient-balance`: Project has insufficient credits

---

#### purchase-bundle-credits
```clarity
(define-public (purchase-bundle-credits
    (bundle-id uint)
    (amount uint))
)
```
Purchases credits from a bundle and mints tokens to the caller.

**Parameters**:
- `bundle-id`: Target bundle ID
- `amount`: Number of credits to purchase

**Returns**: Boolean success

**Errors**:
- `err-not-found`: Bundle not found
- `err-project-inactive`: Bundle is inactive
- `err-invalid-amount`: Invalid purchase amount

---

#### retire-credits
```clarity
(define-public (retire-credits
    (bundle-id uint)
    (amount uint))
)
```
Burns carbon credits to represent actual offset usage.

**Parameters**:
- `bundle-id`: Bundle ID
- `amount`: Credits to retire

**Returns**: Boolean success

**Errors**:
- `err-insufficient-balance`: User has insufficient credits
- `err-invalid-amount`: Invalid amount

---

#### transfer-bundle-credits
```clarity
(define-public (transfer-bundle-credits
    (bundle-id uint)
    (amount uint)
    (recipient principal))
)
```
Transfers bundle credits to another user.

**Parameters**:
- `bundle-id`: Bundle ID
- `amount`: Credits to transfer
- `recipient`: Recipient's principal address

**Returns**: Boolean success

**Errors**:
- `err-insufficient-balance`: Sender has insufficient credits
- `err-invalid-amount`: Invalid transfer amount

---

#### update-project-credits
```clarity
(define-public (update-project-credits
    (project-id uint)
    (new-credits-available uint))
)
```
Updates available credits for a project. Only callable by project owner.

**Parameters**:
- `project-id`: Project ID
- `new-credits-available`: New credit availability

**Returns**: Boolean success

**Errors**:
- `err-not-found`: Project not found
- `err-unauthorized`: Caller is not project owner

---

#### deactivate-project
```clarity
(define-public (deactivate-project (project-id uint)))
```
Deactivates a project. Only callable by project owner.

**Parameters**:
- `project-id`: Project ID to deactivate

**Returns**: Boolean success

**Errors**:
- `err-not-found`: Project not found
- `err-unauthorized`: Caller is not project owner

---

### Read-Only Functions

#### get-project
Returns project details for a given project ID.

#### get-bundle
Returns bundle details for a given bundle ID.

#### get-bundle-allocation
Returns allocation details for a specific project within a bundle.

#### get-user-bundle-balance
Returns user's balance for a specific bundle.

#### get-bundle-supply
Returns total supply for a bundle.

#### get-total-credits-issued
Returns total credits issued across all bundles.

#### get-token-balance
Returns user's total token balance.

#### get-next-project-id
Returns the next available project ID.

#### get-next-bundle-id
Returns the next available bundle ID.

## Deployment Guide

### Local Deployment (Devnet)

1. Start a local Clarinet console:
```bash
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract eco-bundle contracts/eco-bundle.clar
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet contracts check --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` with production parameters

2. Perform security audit of the contract

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Notes

### Access Control
- Project owners have exclusive rights to update and deactivate their projects
- Only project owners can modify credit availability
- Bundle creation is permissionless, but subject to validation checks

### Validation Checks
- All credit amounts must be greater than zero
- Project types must be within valid range (1-5)
- Projects must be active for bundle creation
- Projects must have sufficient credits available
- User balances are validated before transfers and retirements

### Token Safety
- Fungible token follows SIP-010 standard principles
- Credits can only be minted through purchase function
- Retirement permanently burns tokens
- Transfers require sufficient balance

### Known Limitations
- Maximum 10 projects per bundle due to list size constraints
- Project and bundle names limited to 50 ASCII characters
- Registry IDs limited to 100 ASCII characters
- Percentage calculations use basis points (10000 = 100%)

### Best Practices
- Always verify project details before creating bundles
- Monitor credit availability before bundle creation
- Keep registry IDs accurate for external verification
- Implement additional off-chain verification for project legitimacy
- Consider implementing time-locks for high-value operations
- Audit bundle allocations before large purchases

### Recommendations for Production Use
1. Implement comprehensive testing suite
2. Conduct professional security audit
3. Add events/logging for critical operations
4. Consider implementing pause functionality for emergencies
5. Establish governance mechanism for contract upgrades
6. Integrate with established carbon credit registries
7. Implement price oracle for dynamic pricing
8. Add metadata storage for detailed project information

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Resource not found |
| u102 | err-invalid-amount | Invalid amount specified |
| u103 | err-insufficient-balance | Insufficient balance for operation |
| u104 | err-project-exists | Project already exists |
| u105 | err-project-inactive | Project is inactive |
| u106 | err-invalid-allocation | Invalid allocation parameters |
| u107 | err-bundle-exists | Bundle already exists |
| u108 | err-unauthorized | Unauthorized operation |

## Contributing

Contributions are welcome. Please ensure all contributions include:
- Comprehensive tests
- Clear documentation
- Security considerations
- Backwards compatibility analysis

## License

Please refer to the LICENSE file in the repository root for licensing information.

## Support

For issues, questions, or contributions, please open an issue on the project repository.
