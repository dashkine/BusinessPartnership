# BusinessPartnership

A multi-signature wallet smart contract for business partnerships on the Stacks blockchain, requiring unanimous approval from all partners for major expenditures.

## Overview

BusinessPartnership is a Clarity smart contract that implements a multi-signature wallet system designed for business partnerships. The contract ensures that all financial decisions require consensus from all partners, providing transparent and secure management of shared funds.

## Features

- **Multi-Signature Wallet**: All expenditure proposals require unanimous approval from all business partners
- **Partner Management**: Add or remove business partners through the governance system
- **Proposal System**: Create detailed proposals for expenditures with descriptions
- **Transparent Voting**: Track all votes for each proposal with full transparency
- **Automatic Vote Registration**: Proposal creators automatically vote in favor
- **STX Deposits**: Partners can deposit STX tokens into the shared wallet
- **Balance Tracking**: Real-time balance checking and management
- **Execution Safety**: Proposals can only be executed once and require sufficient balance

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Contract Version**: 1.0.0
- **Maximum Partners**: 20 (enforced by partner-list in execute-proposal)

## Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime packaged as a command line tool
- [Stacks Wallet](https://www.hiro.so/wallet) - For mainnet/testnet deployment
- Node.js (optional, for testing utilities)

## Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd BusinessPartnership
```

2. Navigate to the contract directory:
```bash
cd BusinessPartnership_contract
```

3. Verify the installation:
```bash
clarinet --version
```

4. Check the contract:
```bash
clarinet check
```

## Project Structure

```
BusinessPartnership/
├── BusinessPartnership_contract/
│   ├── contracts/
│   │   └── BusinessPartnership.clar    # Main contract
│   ├── settings/
│   │   ├── Devnet.toml                 # Devnet configuration
│   │   ├── Testnet.toml                # Testnet configuration
│   │   └── Mainnet.toml                # Mainnet configuration
│   ├── Clarinet.toml                   # Project configuration
│   ├── package.json
│   └── tsconfig.json
└── README.md
```

## Usage Examples

### Initialize the Contract

After deployment, the contract owner must initialize it:

```clarity
(contract-call? .BusinessPartnership initialize)
```

### Add a Business Partner

Existing partners can add new partners:

```clarity
(contract-call? .BusinessPartnership add-partner 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Deposit STX

Any partner can deposit STX into the partnership wallet:

```clarity
(contract-call? .BusinessPartnership deposit u1000000) ;; Deposit 1 STX (1,000,000 microSTX)
```

### Create a Proposal

Partners can create expenditure proposals:

```clarity
(contract-call? .BusinessPartnership create-proposal
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient
  u500000                                      ;; amount (0.5 STX)
  "Payment for marketing services")            ;; description
```

### Vote on a Proposal

Each partner must vote on proposals:

```clarity
(contract-call? .BusinessPartnership vote-proposal u0 true) ;; Vote YES on proposal #0
```

### Execute a Proposal

Once all partners approve, execute the proposal:

```clarity
(contract-call? .BusinessPartnership execute-proposal
  u0  ;; proposal-id
  (list 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
        'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG))  ;; list of all partners
```

### Check Balance

View the partnership wallet balance:

```clarity
(contract-call? .BusinessPartnership get-balance)
```

### Check Partner Status

Verify if an address is a partner:

```clarity
(contract-call? .BusinessPartnership is-partner 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### initialize
```clarity
(define-public (initialize))
```
Initializes the contract and adds the deployer as the first partner. Can only be called by the contract owner.

**Returns**: `(ok bool)`

**Errors**:
- `err-owner-only (u100)`: Caller is not the contract owner

---

#### add-partner
```clarity
(define-public (add-partner (new-partner principal)))
```
Adds a new business partner to the partnership. Can only be called by existing partners.

**Parameters**:
- `new-partner`: Principal address of the new partner

**Returns**: `(ok bool)`

**Errors**:
- `err-not-partner (u101)`: Caller is not a partner
- `err-already-partner (u102)`: Address is already a partner

---

#### remove-partner
```clarity
(define-public (remove-partner (partner principal)))
```
Removes a business partner from the partnership. Can only be called by existing partners.

**Parameters**:
- `partner`: Principal address of the partner to remove

**Returns**: `(ok bool)`

**Errors**:
- `err-not-partner (u101)`: Caller is not a partner or target is not a partner

---

#### deposit
```clarity
(define-public (deposit (amount uint)))
```
Deposits STX tokens into the partnership wallet.

**Parameters**:
- `amount`: Amount of microSTX to deposit

**Returns**: `(ok uint)` - The deposited amount

**Errors**:
- `err-invalid-amount (u103)`: Amount must be greater than 0
- `err-transfer-failed (u109)`: STX transfer failed

---

#### create-proposal
```clarity
(define-public (create-proposal (recipient principal) (amount uint) (description (string-ascii 256))))
```
Creates a new expenditure proposal. The creator automatically votes YES.

**Parameters**:
- `recipient`: Principal address to receive funds
- `amount`: Amount of microSTX to transfer
- `description`: Description of the proposal (max 256 ASCII characters)

**Returns**: `(ok uint)` - The proposal ID

**Errors**:
- `err-not-partner (u101)`: Caller is not a partner
- `err-invalid-amount (u103)`: Amount must be greater than 0

---

#### vote-proposal
```clarity
(define-public (vote-proposal (proposal-id uint) (approve bool)))
```
Votes on an existing proposal. Each partner can only vote once per proposal.

**Parameters**:
- `proposal-id`: ID of the proposal to vote on
- `approve`: true to approve, false to reject

**Returns**: `(ok bool)`

**Errors**:
- `err-not-partner (u101)`: Caller is not a partner
- `err-proposal-not-found (u104)`: Proposal does not exist
- `err-already-voted (u105)`: Partner has already voted
- `err-proposal-executed (u106)`: Proposal already executed

---

#### execute-proposal
```clarity
(define-public (execute-proposal (proposal-id uint) (partner-list (list 20 principal))))
```
Executes an approved proposal if all partners have voted YES. Transfers funds to the recipient.

**Parameters**:
- `proposal-id`: ID of the proposal to execute
- `partner-list`: List of all partner principals (required for verification)

**Returns**: `(ok bool)`

**Errors**:
- `err-not-partner (u101)`: Caller is not a partner
- `err-proposal-not-found (u104)`: Proposal does not exist
- `err-proposal-executed (u106)`: Proposal already executed
- `err-proposal-not-approved (u107)`: Not all partners have approved
- `err-insufficient-balance (u108)`: Insufficient contract balance
- `err-transfer-failed (u109)`: STX transfer failed

---

### Read-Only Functions

#### is-partner
```clarity
(define-read-only (is-partner (address principal)))
```
Checks if an address is a business partner.

**Parameters**:
- `address`: Principal address to check

**Returns**: `bool`

---

#### get-proposal
```clarity
(define-read-only (get-proposal (proposal-id uint)))
```
Retrieves proposal details.

**Parameters**:
- `proposal-id`: ID of the proposal

**Returns**: `(optional { recipient: principal, amount: uint, description: (string-ascii 256), executed: bool, created-by: principal, created-at: uint })`

---

#### get-vote
```clarity
(define-read-only (get-vote (proposal-id uint) (voter principal)))
```
Retrieves a specific partner's vote on a proposal.

**Parameters**:
- `proposal-id`: ID of the proposal
- `voter`: Principal address of the voter

**Returns**: `(optional bool)`

---

#### get-proposal-nonce
```clarity
(define-read-only (get-proposal-nonce))
```
Gets the current proposal counter (next proposal ID).

**Returns**: `uint`

---

#### get-balance
```clarity
(define-read-only (get-balance))
```
Gets the current STX balance of the partnership wallet.

**Returns**: `uint` - Balance in microSTX

---

#### has-voted-yes
```clarity
(define-read-only (has-voted-yes (proposal-id uint) (voter principal)))
```
Checks if a partner voted YES on a proposal.

**Parameters**:
- `proposal-id`: ID of the proposal
- `voter`: Principal address of the voter

**Returns**: `bool`

---

## Deployment Guide

### Local Development (Clarinet)

1. Start the Clarinet console:
```bash
clarinet console
```

2. Deploy and initialize:
```clarity
(contract-call? .BusinessPartnership initialize)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments apply --manifest-path=deployments/default.testnet-plan.yaml
```

3. Initialize the contract after deployment:
```bash
clarinet run --allow-wallets --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Test thoroughly on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply --manifest-path=deployments/default.mainnet-plan.yaml
```

4. Initialize the contract and add initial partners

5. Transfer initial funds to the contract

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-partner | Caller or target is not a partner |
| u102 | err-already-partner | Address is already a partner |
| u103 | err-invalid-amount | Amount must be greater than zero |
| u104 | err-proposal-not-found | Proposal does not exist |
| u105 | err-already-voted | Partner has already voted on this proposal |
| u106 | err-proposal-executed | Proposal has already been executed |
| u107 | err-proposal-not-approved | Not all partners have approved the proposal |
| u108 | err-insufficient-balance | Contract has insufficient balance |
| u109 | err-transfer-failed | STX transfer failed |
| u110 | err-cannot-remove-last-partner | Cannot remove the last partner |

## Security Considerations

### Consensus Mechanism
- **Unanimous Voting**: All proposals require 100% approval from all partners. This ensures maximum security but requires all partners to be active and responsive.
- **No Veto Power**: Any single partner can block a proposal by not voting or voting NO.

### Partner Management
- **Adding Partners**: Any existing partner can add new partners. Consider implementing a proposal system for adding partners in high-security scenarios.
- **Removing Partners**: Partner removal is direct but should be governed by the proposal system in production environments.
- **Last Partner Protection**: The contract includes safeguards against removing the last partner (err-cannot-remove-last-partner).

### Financial Safety
- **Balance Validation**: The contract checks balance before executing proposals to prevent failed transactions.
- **Single Execution**: Proposals can only be executed once, preventing double-spending.
- **Amount Validation**: All deposits and proposals must have amounts greater than zero.

### Best Practices
1. **Partner List Management**: When executing proposals, ensure the partner-list parameter includes ALL current partners. Missing partners will cause execution to fail.

2. **Regular Audits**: Periodically review all partners and proposals to ensure no unauthorized changes.

3. **Testing**: Thoroughly test on devnet and testnet before mainnet deployment.

4. **Partner Verification**: Always verify partner addresses before adding them. Wrong addresses cannot be easily corrected.

5. **Proposal Descriptions**: Use clear, detailed descriptions for all proposals to maintain transparency.

6. **Backup Access**: Ensure multiple partners have secure access to their private keys to prevent lockouts.

### Known Limitations
- **Maximum 20 Partners**: The execute-proposal function accepts a maximum of 20 partners in the partner-list.
- **No Proposal Cancellation**: Once created, proposals cannot be cancelled, only voted down.
- **No Time Locks**: Proposals don't expire and can be executed at any time after approval.
- **Gas Costs**: Large partner lists may incur higher transaction costs when executing proposals.

## Testing

Run the test suite:

```bash
clarinet test
```

Run specific tests:

```bash
clarinet test --filter <test-name>
```

## Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Test thoroughly on devnet
4. Submit a pull request with detailed description

## License

This project is available for use under standard open-source practices. Please verify licensing terms before commercial use.

## Support

For issues, questions, or contributions:
- Open an issue on the repository
- Review existing proposals and votes
- Check the error codes reference for troubleshooting

## Version History

- **v1.0.0** - Initial release
  - Multi-signature wallet functionality
  - Partner management system
  - Proposal and voting mechanism
  - STX deposit and transfer capabilities
