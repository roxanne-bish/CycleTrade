# CycleTrade

Circular economy protocol tokenizing waste-to-energy conversion, recycling infrastructure, and closed-loop manufacturing through synthetic instruments on the Stacks blockchain.

## Overview

CycleTrade is a decentralized protocol that enables the creation, management, and trading of synthetic instruments representing circular economy assets. The platform supports waste-to-energy conversion facilities, recycling operations, and closed-loop manufacturing systems, providing a tokenized framework for environmental impact tracking and credit issuance.

## Features

- **Asset Registration**: Register and manage circular economy assets including waste-to-energy facilities, recycling infrastructure, and manufacturing systems
- **Environmental Certificates**: Issue and verify environmental impact certificates tracking waste processing, energy generation, and CO2 offsets
- **Credit System**: Fungible token (CYCLE) representing verified environmental impact and circular economy value
- **Synthetic Instruments**: Create pooled asset instruments backed by cycle credits for diversified exposure
- **Operator Authorization**: Multi-user management system allowing asset owners to authorize operators
- **Asset Type Tracking**: Separate balance tracking for different asset types (waste-to-energy, recycling, manufacturing)
- **Protocol Governance**: Owner-controlled fee structure and certificate verification system

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Token Standard**: SIP-010 Fungible Token
- **Token Name**: CycleTrade Credit
- **Token Symbol**: CYCLE
- **Decimals**: 6
- **Contract Version**: 1.0.0

### Asset Types

1. **Waste-to-Energy** (Type ID: 1)
2. **Recycling** (Type ID: 2)
3. **Closed-Loop Manufacturing** (Type ID: 3)

### Error Codes

- `u100` - Owner only operation
- `u101` - Asset/certificate not found
- `u102` - Unauthorized access
- `u103` - Invalid amount
- `u104` - Insufficient balance
- `u105` - Already exists
- `u106` - Asset inactive
- `u107` - Invalid parameters

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v2.0 or higher
- [Node.js](https://nodejs.org/) v18 or higher
- [Stacks Wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd CycleTrade
```

2. Install dependencies:
```bash
cd CycleTrade_contract
npm install
```

3. Verify installation:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage Examples

### Registering a Circular Economy Asset

```clarity
;; Register a waste-to-energy facility
(contract-call? .CycleTrade register-asset
    u1                                  ;; asset-type: waste-to-energy
    "Solar Waste Converter Alpha"       ;; name
    u50000                              ;; capacity: 50,000 units
    u85                                 ;; efficiency-rating: 85%
    "Portland, Oregon, USA"             ;; location
)
;; Returns: (ok u1) - asset ID
```

### Issuing an Environmental Impact Certificate

```clarity
;; Issue certificate for waste processing activity
(contract-call? .CycleTrade issue-certificate
    u1          ;; asset-id
    u1000       ;; amount: 1,000 units of waste processed
    u5000       ;; energy-generated: 5,000 kWh
    u800        ;; co2-offset: 800 kg CO2
)
;; Returns: (ok u1) - certificate ID
```

### Verifying Certificate and Minting Credits

```clarity
;; Contract owner verifies certificate (mints credits)
(contract-call? .CycleTrade verify-certificate u1)
;; Credits calculated: amount + (energy/10) + (co2/100)
;; Example: 1000 + 500 + 8 = 1508 CYCLE credits minted
```

### Transferring Credits

```clarity
;; Transfer CYCLE credits to another user
(contract-call? .CycleTrade transfer-credits
    u1000                                        ;; amount
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient
)
```

### Creating a Synthetic Instrument

```clarity
;; Create pooled asset instrument backed by credits
(contract-call? .CycleTrade create-synthetic-instrument
    "Green Energy Pool Alpha"  ;; name
    u1                        ;; asset-type: waste-to-energy
    u10000                    ;; credit-backing: 10,000 CYCLE credits locked
)
;; Returns: (ok instrument-id)
```

### Querying Asset Information

```clarity
;; Get asset details
(contract-call? .CycleTrade get-asset u1)

;; Get certificate details
(contract-call? .CycleTrade get-certificate u1)

;; Get credit balance
(contract-call? .CycleTrade get-credit-balance tx-sender)

;; Get protocol statistics
(contract-call? .CycleTrade get-protocol-stats)
```

## Contract Functions Documentation

### Public Functions

#### initialize
```clarity
(define-public (initialize))
```
One-time initialization function that mints initial token supply to contract owner. Owner-only operation.

**Returns**: `(ok true)` on success

---

#### register-asset
```clarity
(define-public (register-asset
    (asset-type uint)
    (name (string-ascii 50))
    (capacity uint)
    (efficiency-rating uint)
    (location (string-ascii 100))))
```
Registers a new circular economy asset in the protocol.

**Parameters**:
- `asset-type`: Type ID (1=waste-to-energy, 2=recycling, 3=manufacturing)
- `name`: Asset name (max 50 characters)
- `capacity`: Processing capacity in standard units
- `efficiency-rating`: Efficiency score (0-100)
- `location`: Physical location (max 100 characters)

**Returns**: `(ok asset-id)` - unique asset identifier

**Requirements**:
- Valid asset type (1-3)
- Efficiency rating between 0-100
- Capacity greater than 0

---

#### issue-certificate
```clarity
(define-public (issue-certificate
    (asset-id uint)
    (amount uint)
    (energy-generated uint)
    (co2-offset uint)))
```
Issues an environmental impact certificate for asset activity.

**Parameters**:
- `asset-id`: Target asset ID
- `amount`: Amount of waste processed/recycled/manufactured
- `energy-generated`: Energy produced in kWh
- `co2-offset`: CO2 offset in kilograms

**Returns**: `(ok certificate-id)` - unique certificate identifier

**Requirements**:
- Caller must be asset owner
- Asset must be active
- Amount must be greater than 0

---

#### verify-certificate
```clarity
(define-public (verify-certificate (certificate-id uint)))
```
Verifies an environmental certificate and mints corresponding credits. Owner-only operation.

**Parameters**:
- `certificate-id`: Certificate to verify

**Returns**: `(ok credits-minted)` - amount of CYCLE credits minted

**Credit Calculation**:
```
credits = amount + (energy-generated / 10) + (co2-offset / 100)
```

**Requirements**:
- Only contract owner can verify
- Certificate must not be already verified

---

#### transfer-credits
```clarity
(define-public (transfer-credits (amount uint) (recipient principal)))
```
Transfers CYCLE credits from sender to recipient.

**Parameters**:
- `amount`: Number of credits to transfer
- `recipient`: Recipient principal address

**Returns**: `(ok true)` on success

**Requirements**:
- Sender must have sufficient balance
- Amount must be greater than 0

---

#### create-synthetic-instrument
```clarity
(define-public (create-synthetic-instrument
    (name (string-ascii 50))
    (asset-type uint)
    (credit-backing uint)))
```
Creates a synthetic instrument backed by locked CYCLE credits.

**Parameters**:
- `name`: Instrument name (max 50 characters)
- `asset-type`: Associated asset type
- `credit-backing`: Amount of credits to lock as backing

**Returns**: `(ok instrument-id)` - unique instrument identifier

**Requirements**:
- Caller must have sufficient credit balance
- Credits are transferred to contract custody

---

#### authorize-operator
```clarity
(define-public (authorize-operator (asset-id uint) (operator principal)))
```
Authorizes an operator to manage an asset.

**Parameters**:
- `asset-id`: Target asset ID
- `operator`: Principal to authorize

**Returns**: `(ok true)` on success

**Requirements**:
- Caller must be asset owner

---

#### deactivate-asset
```clarity
(define-public (deactivate-asset (asset-id uint)))
```
Deactivates an asset, preventing new certificate issuance.

**Parameters**:
- `asset-id`: Asset to deactivate

**Returns**: `(ok true)` on success

**Requirements**:
- Caller must be asset owner

---

#### update-protocol-fee
```clarity
(define-public (update-protocol-fee (new-fee uint)))
```
Updates the protocol fee percentage. Owner-only operation.

**Parameters**:
- `new-fee`: New fee in basis points (250 = 2.5%)

**Returns**: `(ok true)` on success

**Requirements**:
- Only contract owner can update
- Fee cannot exceed 1000 basis points (10%)

---

### Read-Only Functions

#### get-asset
```clarity
(define-read-only (get-asset (asset-id uint)))
```
Returns asset details including owner, type, capacity, efficiency, location, status, and total output.

---

#### get-certificate
```clarity
(define-read-only (get-certificate (certificate-id uint)))
```
Returns certificate details including asset ID, issuer, amounts, energy generated, CO2 offset, timestamp, and verification status.

---

#### get-synthetic-instrument
```clarity
(define-read-only (get-synthetic-instrument (instrument-id uint)))
```
Returns synthetic instrument details including name, asset type, total value, credit backing, creator, and active status.

---

#### get-credit-balance
```clarity
(define-read-only (get-credit-balance (account principal)))
```
Returns the total CYCLE credit balance for an account.

---

#### get-typed-balance
```clarity
(define-read-only (get-typed-balance (owner principal) (asset-type uint)))
```
Returns the credit balance for a specific asset type.

---

#### is-authorized-operator
```clarity
(define-read-only (is-authorized-operator (asset-id uint) (operator principal)))
```
Checks if an operator is authorized for an asset.

---

#### get-protocol-stats
```clarity
(define-read-only (get-protocol-stats))
```
Returns protocol-wide statistics including total assets, certificates, credits issued, and protocol fee.

---

#### Token Information Functions
```clarity
(define-read-only (get-name))          ;; Returns: "CycleTrade Credit"
(define-read-only (get-symbol))        ;; Returns: "CYCLE"
(define-read-only (get-decimals))      ;; Returns: u6
(define-read-only (get-total-supply))  ;; Returns: total credits issued
```

## Deployment Guide

### Local Development (Clarinet)

1. Check contract syntax:
```bash
clarinet check
```

2. Open Clarinet console for testing:
```bash
clarinet console
```

3. Run test suite:
```bash
cd CycleTrade_contract
npm test
```

### Testnet Deployment

1. Configure your deployment wallet in `Clarinet.toml`

2. Generate deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply -p <deployment-plan>
```

4. Initialize the contract (as contract owner):
```bash
stx call-contract <contract-address> CycleTrade initialize
```

### Mainnet Deployment

1. Audit the contract thoroughly (recommended: professional security audit)

2. Generate mainnet deployment plan:
```bash
clarinet deployment generate --mainnet
```

3. Review and apply deployment:
```bash
clarinet deployment apply -p <deployment-plan>
```

4. Initialize the contract:
```bash
stx call-contract <contract-address> CycleTrade initialize
```

5. Verify contract on explorer:
- Visit https://explorer.stacks.co
- Search for your contract address

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to initialize the contract, verify certificates (mint credits), and update protocol fees
- **Asset Owners**: Can issue certificates, authorize operators, and deactivate their assets
- **Authorized Operators**: Can be granted specific permissions by asset owners
- **General Users**: Can register assets, transfer credits, and create synthetic instruments

### Best Practices

1. **Certificate Verification**: Only the contract owner can verify certificates and mint credits. Implement a robust off-chain verification process before calling `verify-certificate`

2. **Asset Capacity**: Validate that certificate amounts do not exceed asset capacity in off-chain systems

3. **Credit Backing**: When creating synthetic instruments, credits are locked in the contract. Ensure proper redemption mechanisms in future versions

4. **Operator Authorization**: Carefully manage operator authorizations and revoke when necessary

5. **Asset Deactivation**: Deactivated assets cannot issue new certificates. This is permanent in the current version

6. **Protocol Fee**: The protocol fee is stored but not currently applied in transactions. Future versions should implement fee collection

### Known Limitations

1. **No Asset Reactivation**: Once deactivated, assets cannot be reactivated in the current version
2. **No Operator Deauthorization**: Operator authorization cannot be revoked once granted
3. **No Synthetic Instrument Redemption**: Credits locked in synthetic instruments cannot be redeemed in the current version
4. **No Transfer Fees**: Protocol fees are not automatically collected on credit transfers
5. **No Time-based Expiry**: Certificates and assets do not have expiration mechanisms
6. **Initial Supply**: The initialize function mints 1,000,000,000,000 credits (1 trillion with 6 decimals) to the contract owner

### Audit Recommendations

Before mainnet deployment, consider professional auditing of:
- Access control mechanisms
- Token minting logic and credit calculations
- Synthetic instrument backing and redemption flows
- Operator authorization system
- Integer overflow/underflow scenarios (though Clarity provides built-in protection)

## Protocol Economics

### Credit Issuance Formula

When a certificate is verified, credits are calculated as:
```
Credits = Amount + (Energy Generated / 10) + (CO2 Offset / 100)
```

This formula rewards:
- Direct circular economy activity (waste processing/recycling/manufacturing)
- Energy generation from waste
- CO2 offset achievements

### Fee Structure

- Default protocol fee: 2.5% (250 basis points)
- Maximum protocol fee: 10% (1000 basis points)
- Current implementation: Fees are configured but not collected (future enhancement)

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `npm test`
5. Submit a pull request with a clear description

## License

This project is provided as-is for evaluation and educational purposes. Consult with legal counsel before deploying to production environments.

## Support

For questions, issues, or feature requests:
- Open an issue in the repository
- Review existing documentation
- Check the Clarity language documentation: https://docs.stacks.co/clarity

## Roadmap

Potential future enhancements:
- Operator deauthorization mechanism
- Asset reactivation functionality
- Synthetic instrument redemption system
- Automated protocol fee collection
- Time-based certificate expiration
- Multi-signature verification for high-value certificates
- Integration with IoT devices for automated certificate issuance
- Cross-chain bridge for credit portability
- Governance token for protocol parameter voting
- Batch operations for gas efficiency

---

Built with Clarity on Stacks blockchain for a sustainable circular economy.
