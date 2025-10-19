# ClinicalTrial

A multi-signature wallet smart contract for clinical trials requiring approval from researcher, sponsor, and Institutional Review Board (IRB) before executing any transaction.

## Description

ClinicalTrial is a Clarity smart contract designed to manage funds for medical research trials on the Stacks blockchain. The contract implements a 3-of-3 multi-signature mechanism that ensures all three key stakeholders (researcher, sponsor, and IRB) must approve any expenditure before funds can be released. This provides transparency, accountability, and regulatory compliance for clinical trial funding.

## Features

- **Multi-Signature Authorization**: Requires unanimous approval (3-of-3) from researcher, sponsor, and IRB
- **Proposal-Based Spending**: All fund transfers require creating and approving proposals
- **Time-Based Expiration**: Proposals have expiration blocks to ensure timely decision-making
- **Approval Tracking**: Real-time tracking of who has approved each proposal
- **Revocable Approvals**: Signers can revoke their approval before execution
- **Secure Fund Management**: STX deposits and withdrawals with built-in safety checks
- **Transparent Balance Checking**: Public function to verify contract balance
- **One-Time Initialization**: Signers can only be set once by the contract owner
- **Detailed Error Handling**: Comprehensive error codes for all failure scenarios

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Contract Type**: Multi-signature wallet
- **Token Support**: STX (native Stacks token)
- **Signature Requirement**: 3-of-3 (Researcher, Sponsor, IRB)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed on your system
- Node.js (v14 or higher)
- Git

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ClinicalTrial
```

2. Navigate to the contract directory:
```bash
cd ClinicalTrial_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the contract compiles:
```bash
clarinet check
```

5. Run the Clarinet console for testing:
```bash
clarinet console
```

## Usage Examples

### Initializing the Contract

The contract owner must initialize the three signers before any operations can occur:

```clarity
(contract-call? .ClinicalTrial initialize-signers
  'ST1RESEARCHER_ADDRESS
  'ST2SPONSOR_ADDRESS
  'ST3IRB_ADDRESS
)
```

### Depositing Funds

Any party can deposit STX into the contract:

```clarity
(contract-call? .ClinicalTrial deposit u1000000)
```

### Creating a Spending Proposal

Any authorized signer can create a proposal:

```clarity
(contract-call? .ClinicalTrial create-proposal
  'ST1RECIPIENT_ADDRESS
  u500000
  "Equipment purchase for Phase 2 trial"
  u1000  ;; expiration block height
)
;; Returns (ok u0) - proposal ID 0
```

### Approving a Proposal

Each signer must approve the proposal:

```clarity
;; Researcher approves
(contract-call? .ClinicalTrial approve-proposal u0)

;; Sponsor approves
(contract-call? .ClinicalTrial approve-proposal u0)

;; IRB approves
(contract-call? .ClinicalTrial approve-proposal u0)
```

### Executing a Proposal

After all three approvals, any party can execute:

```clarity
(contract-call? .ClinicalTrial execute-proposal u0)
```

### Checking Proposal Status

View approval status for a proposal:

```clarity
(contract-call? .ClinicalTrial get-approval-status u0)
;; Returns:
;; {
;;   researcher-approved: true,
;;   sponsor-approved: true,
;;   irb-approved: true,
;;   total-approvals: u3
;; }
```

### Viewing Contract Balance

Check the current STX balance:

```clarity
(contract-call? .ClinicalTrial get-contract-balance)
```

### Revoking an Approval

A signer can revoke their approval before execution:

```clarity
(contract-call? .ClinicalTrial revoke-approval u0)
```

## Contract Functions Documentation

### Public Functions

#### `initialize-signers`
Initializes the three required signers (can only be called once by contract owner).

**Parameters:**
- `researcher-addr` (principal): Address of the researcher
- `sponsor-addr` (principal): Address of the trial sponsor
- `irb-addr` (principal): Address of the IRB representative

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only (u100)`: Only contract owner can call
- `err-signers-already-set (u109)`: Signers already initialized

---

#### `deposit`
Deposits STX into the contract.

**Parameters:**
- `amount` (uint): Amount of STX to deposit (in microSTX)

**Returns:** `(response bool uint)`

**Errors:**
- `err-invalid-amount (u107)`: Amount must be greater than 0

---

#### `create-proposal`
Creates a new spending proposal.

**Parameters:**
- `recipient` (principal): Address to receive funds
- `amount` (uint): Amount to transfer (in microSTX)
- `memo` (string-ascii 256): Description of the proposal
- `expiration` (uint): Block height when proposal expires

**Returns:** `(response uint uint)` - Returns proposal ID on success

**Errors:**
- `err-signers-not-set (u108)`: Signers must be initialized first
- `err-not-authorized (u101)`: Caller must be an authorized signer
- `err-invalid-amount (u107)`: Amount must be greater than 0
- `err-invalid-recipient (u110)`: Recipient cannot be the contract itself
- `err-proposal-expired (u104)`: Expiration must be in the future

---

#### `approve-proposal`
Approves a spending proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to approve

**Returns:** `(response bool uint)`

**Errors:**
- `err-signers-not-set (u108)`: Signers must be initialized first
- `err-not-authorized (u101)`: Caller must be an authorized signer
- `err-proposal-not-found (u103)`: Proposal does not exist
- `err-already-approved (u102)`: Caller has already approved this proposal
- `err-proposal-already-executed (u105)`: Proposal has already been executed
- `err-proposal-expired (u104)`: Proposal has expired

---

#### `execute-proposal`
Executes a proposal that has received all required approvals.

**Parameters:**
- `proposal-id` (uint): ID of the proposal to execute

**Returns:** `(response bool uint)`

**Errors:**
- `err-signers-not-set (u108)`: Signers must be initialized first
- `err-proposal-not-found (u103)`: Proposal does not exist
- `err-proposal-already-executed (u105)`: Proposal has already been executed
- `err-proposal-expired (u104)`: Proposal has expired
- `err-insufficient-approvals (u106)`: All three signers must approve

---

#### `revoke-approval`
Revokes a previously given approval (only possible before execution).

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(response bool uint)`

**Errors:**
- `err-signers-not-set (u108)`: Signers must be initialized first
- `err-not-authorized (u101)`: Caller must be an authorized signer who has approved
- `err-proposal-not-found (u103)`: Proposal does not exist
- `err-proposal-already-executed (u105)`: Cannot revoke after execution

---

### Read-Only Functions

#### `get-proposal`
Retrieves proposal details by ID.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `(optional { recipient: principal, amount: uint, memo: (string-ascii 256), executed: bool, expiration: uint, created-by: principal })`

---

#### `get-signers`
Returns the three authorized signers.

**Returns:** `{ researcher: (optional principal), sponsor: (optional principal), irb: (optional principal) }`

---

#### `get-approval-status`
Gets the approval status for a specific proposal.

**Parameters:**
- `proposal-id` (uint): ID of the proposal

**Returns:** `{ researcher-approved: bool, sponsor-approved: bool, irb-approved: bool, total-approvals: uint }`

---

#### `get-contract-balance`
Returns the current STX balance held by the contract.

**Returns:** `uint` - Balance in microSTX

---

#### `is-signers-initialized`
Checks if the signers have been initialized.

**Returns:** `bool`

---

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and initialize:
```clarity
(contract-call? .ClinicalTrial initialize-signers tx-sender tx-sender tx-sender)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

3. Initialize the contract with real addresses:
```bash
clarinet run deploy-testnet.ts
```

### Mainnet Deployment

1. Review and audit the contract thoroughly

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Update deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Execute deployment:
```bash
clarinet deployments apply --mainnet
```

5. Initialize signers immediately after deployment:
```clarity
(contract-call? .ClinicalTrial initialize-signers
  '<RESEARCHER_PRINCIPAL>
  '<SPONSOR_PRINCIPAL>
  '<IRB_PRINCIPAL>
)
```

## Security Notes

### Critical Security Considerations

1. **One-Time Initialization**: The `initialize-signers` function can only be called once. Ensure the correct addresses are used during initialization, as this cannot be changed.

2. **Contract Owner Responsibility**: The contract owner (deployer) has the exclusive right to initialize signers. Keep the deployment keys secure until initialization is complete.

3. **Unanimous Approval Required**: All three signers (researcher, sponsor, IRB) must approve every proposal. There is no threshold or fallback mechanism.

4. **Expiration Management**: Proposals have expiration blocks. Monitor block heights to ensure proposals are approved and executed before expiration.

5. **Irrevocable Execution**: Once a proposal is executed, it cannot be reversed. Verify all details before approving.

6. **No Emergency Functions**: The contract does not include emergency withdrawal or pause functions. This is by design for clinical trial transparency, but consider the implications.

7. **Fund Recovery**: Ensure at least one signer maintains access. If all signers lose access, funds cannot be recovered.

8. **Address Verification**: Always verify recipient addresses in proposals. Transfers to incorrect addresses cannot be reversed.

### Best Practices

- **Test Thoroughly**: Use devnet and testnet extensively before mainnet deployment
- **Multi-Party Review**: Have all three parties review and test the contract
- **Address Verification**: Double-check all principal addresses during initialization
- **Documentation**: Keep detailed records of all proposals and approvals
- **Time Buffers**: Set reasonable expiration periods (not too short, not too long)
- **Regular Monitoring**: Check approval status and contract balance regularly
- **Secure Key Management**: All three signers should use hardware wallets or secure key management

### Audit Recommendations

Before production use, consider:
- Professional smart contract audit
- Formal verification of critical functions
- Penetration testing
- Legal review for regulatory compliance with clinical trial regulations

## Error Codes Reference

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Only contract owner can perform this action |
| u101 | err-not-authorized | Caller is not an authorized signer |
| u102 | err-already-approved | Signer has already approved this proposal |
| u103 | err-proposal-not-found | Proposal ID does not exist |
| u104 | err-proposal-expired | Proposal has passed its expiration block |
| u105 | err-proposal-already-executed | Proposal has already been executed |
| u106 | err-insufficient-approvals | Not all three signers have approved |
| u107 | err-invalid-amount | Amount must be greater than zero |
| u108 | err-signers-not-set | Signers must be initialized first |
| u109 | err-signers-already-set | Signers have already been initialized |
| u110 | err-invalid-recipient | Invalid recipient address |

## License

Please refer to the LICENSE file in the repository for licensing information.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs and feature requests.

## Support

For questions or issues:
- Open an issue in the repository
- Review existing documentation
- Check Clarity language documentation at [clarity-lang.org](https://clarity-lang.org)

## Version

Current Version: 1.0.0
