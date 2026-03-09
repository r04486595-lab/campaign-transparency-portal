## Overview

The Campaign Transparency Portal enables candidates, donors, and the public to verify all campaign financial activities on-chain. This smart contract provides immutable records of donations received and spending made by political campaigns, creating an auditable trail that promotes accountability in electoral processes.

## Core Features

### Campaign Management
- Register new political campaigns with candidate information
- Set campaign spending limits and financial goals
- Track campaign status (active, suspended, completed)
- Update campaign information and compliance status

### Donation Tracking
- Record individual donations with donor information
- Support anonymous and identified contributions
- Enforce donation limits per contributor
- Track donation timestamps and amounts
- Generate unique donation receipts

### Expenditure Recording
- Log all campaign spending with detailed categories
- Associate expenses with specific vendors and purposes
- Track spending against budgets
- Monitor real-time available funds
- Prevent overspending beyond available balance

### Financial Reporting
- Calculate total donations received per campaign
- Aggregate spending by category
- Compute remaining campaign funds
- Generate donor contribution summaries
- Track spending patterns over time

### Transparency Features
- Public access to all financial records
- Real-time balance updates
- Donation and expenditure history
- Compliance violation tracking
- Audit trail for all transactions

## Technical Specifications

### Data Structures

**Campaigns**: Stores campaign registration data including candidate name, office sought, spending limits, and current financial status.

**Donations**: Records individual contributions with donor details, amounts, timestamps, and anonymity preferences.

**Expenditures**: Logs spending transactions with vendor information, purpose, category, and timestamps.

### Key Functions

- `register-campaign`: Initialize a new campaign with candidate details
- `record-donation`: Log incoming campaign contributions
- `record-expenditure`: Document campaign spending
- `update-campaign-status`: Modify campaign operational status
- `get-campaign-balance`: Calculate current available funds
- `get-total-donations`: Sum all contributions for a campaign
- `get-total-spending`: Aggregate all expenditures
- `get-donation-history`: Retrieve contributor records
- `get-spending-by-category`: Analyze expenses by type

## Use Cases

1. **Campaign Managers**: Register campaigns, record all financial activities, monitor budgets
2. **Donors**: Verify their contributions were properly recorded and allocated
3. **Election Officials**: Audit campaign finances for compliance violations
4. **Voters**: Review candidate funding sources and spending priorities
5. **Journalists**: Investigate campaign finance patterns and potential irregularities

## Security Considerations

- Only authorized campaign staff can register campaigns
- Donation limits enforced programmatically
- Expenditures cannot exceed available funds
- All records are immutable once created
- Campaign IDs are unique and sequential

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks blockchain wallet for testing

### Installation

```bash
clarinet check
clarinet test
clarinet console
```

### Development

The contract is located in `contracts/campaign-transparency.clar` and follows Clarity best practices for data integrity and access control.

## Project Structure

```
campaign-transparency-portal/
├── contracts/
│   └── campaign-transparency.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## License

MIT License - Open source for public benefit

## Contributing

This is a transparency-focused public good. Contributions that enhance accountability and auditability are welcome.
