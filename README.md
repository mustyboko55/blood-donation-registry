
## Overview

This smart contract provides a transparent and immutable registry for blood donation activities. It enables healthcare facilities to register donors, record donations, track blood inventory, and reward contributors with tokens for their life-saving contributions.

## Core Features

### Donor Management
- Register new donors with blood type and contact information
- Verify donor eligibility and health status
- Track donation history and frequency
- Maintain donor reputation scores

### Donation Tracking
- Record individual donation events with timestamps
- Track blood type, quantity, and collection location
- Monitor donation intervals for safety compliance
- Generate unique donation IDs for traceability

### Inventory Management
- Real-time blood supply tracking by type
- Expiration date monitoring
- Usage and distribution logging
- Emergency supply alerts

### Incentive System
- Token rewards for successful donations
- Bonus multipliers for rare blood types
- Milestone achievements and special recognition
- Referral rewards for bringing new donors

## Technical Specifications

- **Language**: Clarity
- **Platform**: Stacks Blockchain
- **Development Tool**: Clarinet
- **Contract Type**: Single-contract architecture

## Blood Types Supported

- O-negative (Universal Donor)
- O-positive
- A-negative
- A-positive
- B-negative
- B-positive
- AB-negative
- AB-positive

## Security Features

- Role-based access control (administrators and healthcare facilities)
- Donor privacy protection
- Immutable donation records
- Administrative oversight for sensitive operations

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation
```bash
git clone <repository-url>
cd blood-donation-registry
npm install
```

### Verification
```bash
clarinet check
```

### Testing
```bash
clarinet test
```

## Contract Functions

### Public Functions
- `register-donor`: Register a new blood donor
- `record-donation`: Log a new donation event
- `claim-reward`: Donors claim their earned tokens
- `update-inventory`: Healthcare facilities update blood stock
- `transfer-blood`: Record blood usage and transfers

### Read-Only Functions
- `get-donor-info`: Retrieve donor profile and statistics
- `get-donation-history`: View complete donation records
- `get-inventory-status`: Check current blood supply
- `calculate-rewards`: Preview reward amounts
- `check-eligibility`: Verify if donor can donate

### Administrative Functions
- `add-facility`: Register authorized healthcare facilities
- `update-reward-rates`: Modify incentive parameters
- `emergency-override`: Handle critical situations

## Donation Eligibility Rules

- Minimum 56 days between whole blood donations
- Donors must be active and verified
- Health status must be approved
- No current suspension or restrictions

## Reward Structure

- **Standard Donation**: Base reward tokens
- **Rare Blood Types** (O-neg, AB-neg): 1.5x multiplier
- **Milestone Bonuses**: Additional rewards at 5, 10, 25, 50 donations
- **Emergency Donations**: 2x multiplier during shortages

## Data Privacy

All personally identifiable information is stored off-chain. The blockchain stores only:
- Hashed donor identifiers
- Blood type and donation statistics
- Reward balances and claim history
- Facility verification status

## License

MIT License

## Contributing

This is a demonstration project showcasing blockchain applications in healthcare supply chain management.

## Support

For questions or issues, please refer to the project documentation or submit an issue report.
