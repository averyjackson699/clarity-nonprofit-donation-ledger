# Clarity Nonprofit Donation Ledger

A transparent donation tracking ledger for NGOs and nonprofit organizations, built on the Stacks blockchain using Clarity smart contracts.

## Overview

This project provides a comprehensive donation management system that enables:
- **Transparent Donation Tracking**: All donations are recorded on-chain with full traceability
- **Expenditure Logging**: Track how funds are spent across different projects
- **Donor Governance**: Donors can vote on fund allocation decisions
- **Impact Verification**: Verified logs of project impact and fund usage

## Features

### Donation Management
- Accept donations from multiple donors
- Track donation amounts and timestamps
- Associate donations with specific projects or general funds
- Maintain transparent donor records (addresses only, privacy-preserved)

### Project & Expenditure Tracking
- Create and manage fundraising projects
- Log expenditures tied to specific projects
- Track project goals, current funding, and spending
- Maintain detailed expenditure history

### Donor Governance
- Enable donors to vote on fund allocation proposals
- Weighted voting based on contribution amounts
- Transparent voting records
- Proposal lifecycle management (pending, active, executed, rejected)

### Impact Reporting
- Record verified impact logs for completed projects
- Link expenditures to measurable outcomes
- Provide transparency for donor confidence
- Immutable audit trail

## Smart Contracts

### donation-core.clar
The main contract handling all donation ledger functionality:
- Donation acceptance and tracking
- Project creation and management
- Expenditure logging
- Voting mechanism for fund allocation
- Impact verification and reporting

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone https://github.com/averyjackson699/clarity-nonprofit-donation-ledger.git
cd clarity-nonprofit-donation-ledger

# Install dependencies
npm install
```

### Testing

```bash
# Run all tests
npm test

# Check contract syntax
clarinet check
```

## Project Structure

```
clarity-nonprofit-donation-ledger/
├── contracts/
│   └── donation-core.clar       # Main donation ledger contract
├── tests/
│   └── donation-core.test.ts    # Contract tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml                # Project configuration
└── README.md
```

## Use Cases

### For NGOs
- Build donor trust through complete transparency
- Streamline donation management
- Demonstrate accountability with on-chain records
- Enable community participation in fund allocation

### For Donors
- Verify how donations are used
- Participate in governance decisions
- Track project impact
- Maintain donation history

## Security Considerations

- All financial transactions are recorded immutably on the blockchain
- Contract uses Clarity's built-in safety features
- No admin backdoors or privileged access
- Transparent and auditable code

## License

MIT License

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## Contact

For questions or support, please open an issue on GitHub.
