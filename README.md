
A blockchain-based platform for vetting and rating charitable organizations through transparent on-chain activity tracking and community-driven verification.

## Overview

This smart contract enables a decentralized system where charities can register, submit their activities, and receive ratings from verified auditors. The platform tracks donation flows, project milestones, and maintains reputation scores to help donors make informed decisions.

## Core Features

### Charity Registration
- Organizations register with their details and verification documents
- Submit proof of legal status and mission statements
- Track registration timestamps and approval status

### Activity Logging
- Charities log their donation receipts and expenditures
- Record project milestones and impact metrics
- Maintain transparent financial trails

### Auditor Network
- Verified auditors can evaluate charity activities
- Submit ratings based on transparency, efficiency, and impact
- Build auditor reputation through consistent quality reviews

### Rating System
- Multi-dimensional scoring: transparency, impact, efficiency, governance
- Weighted average calculations based on auditor reputation
- Historical rating tracking for trend analysis

### Reputation Management
- Charity reputation scores derived from auditor ratings
- Penalty system for fraudulent activities or misreporting
- Reward mechanism for high-performing organizations

## Contract Functions

### Registration
- `register-charity` - Submit organization details for verification
- `approve-charity` - Admin approval of registered charities
- `register-auditor` - Apply as verified auditor

### Activity Tracking
- `log-donation-received` - Record incoming donations
- `log-expenditure` - Document spending with receipts
- `submit-milestone` - Report project achievements

### Evaluation
- `submit-rating` - Auditors rate charity performance
- `flag-suspicious-activity` - Report potential fraud
- `verify-activity` - Confirm legitimacy of logged actions

### Queries
- `get-charity-info` - Retrieve organization details
- `get-charity-rating` - Fetch current scores
- `get-activity-history` - Review past transactions
- `get-auditor-stats` - Check auditor performance

## Technical Architecture

Built with Clarity smart contract language, deployed on Stacks blockchain. Uses maps for efficient data storage and retrieval, with principal-based access control ensuring only authorized parties can modify sensitive data.

## Usage

1. Deploy contract to Stacks blockchain
2. Admin registers initial auditors
3. Charities submit registration applications
4. Approved charities begin logging activities
5. Auditors review and rate based on on-chain evidence
6. Donors query ratings before contributing

## Security Considerations

- Role-based access control for sensitive operations
- Time-locked rating submissions to prevent manipulation
- Multi-signature requirements for high-value operations
- Immutable audit trails for all activities

## Development

Requires Clarinet CLI for local development and testing.

```bash
clarinet check
clarinet test
clarinet console
```

## License

MIT License - Open source for transparent governance
