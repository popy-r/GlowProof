# GlowProof

A protocol that tokenizes cosmetic ingredient lists and testing data, securing on-chain verification of product claims.

## Overview

GlowProof is a Clarity smart contract deployed on the Stacks blockchain that enables cosmetic brands and manufacturers to register their products, have them verified by authorized testing laboratories, and receive NFT certificates as proof of compliance. The protocol creates an immutable, transparent record of cosmetic product ingredients and test results, allowing consumers to verify product claims independently.

## Features

### Product Registration
- Register cosmetic products with name, brand, and ingredient information
- Store cryptographic hashes of ingredient lists for tamper-proof verification
- Link to off-chain ingredient data via URI references
- Track product ownership and enable transfers

### Verification System
- Authorized verifier management (testing labs, certification bodies)
- Multi-status product lifecycle: Pending, Verified, Rejected, Revoked
- Verifier-only test result submission
- Product verification and rejection workflows

### Test Records
- Submit and store test results linked to products
- Record test type, results hash, pass/fail status, and testing lab
- Link to detailed test notes via URI
- Support for multiple tests per product (up to 20)

### NFT Certificates
- Issue non-fungible token certificates for verified products
- Configurable validity periods (block-based expiry)
- Certificate ownership transfers with product transfers
- On-chain certificate verification and expiry checking

### Ingredient Verification
- Hash-based ingredient list verification
- Anyone can verify if a provided hash matches the registered ingredients
- Off-chain storage support via URI references with on-chain integrity checks

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| NFT Standard | SIP-009 Compatible |
| Max Products per Owner | 50 |
| Max Tests per Product | 20 |

### Status Codes

| Status | Code | Description |
|--------|------|-------------|
| PENDING | 0 | Product registered, awaiting verification |
| VERIFIED | 1 | Product verified by authorized verifier |
| REJECTED | 2 | Product rejected during verification |
| REVOKED | 3 | Previously verified product had verification revoked |

### Error Codes

| Error | Code | Description |
|-------|------|-------------|
| ERR-NOT-AUTHORIZED | u100 | Caller lacks required permissions |
| ERR-PRODUCT-NOT-FOUND | u101 | Specified product ID does not exist |
| ERR-PRODUCT-ALREADY-EXISTS | u102 | Product already registered |
| ERR-INVALID-STATUS | u103 | Operation not valid for current product status |
| ERR-TEST-NOT-FOUND | u104 | Specified test ID does not exist |
| ERR-ALREADY-VERIFIED | u105 | Product already verified |
| ERR-NOT-VERIFIER | u106 | Caller is not an authorized verifier |
| ERR-INVALID-INPUT | u107 | Invalid input parameters provided |
| ERR-CERTIFICATE-EXISTS | u108 | Certificate already issued for product |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher (for testing)
- [Stacks Wallet](https://www.hiro.so/wallet) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-username/GlowProof.git
cd GlowProof
```

2. Navigate to the contract directory:
```bash
cd GlowProof_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the setup:
```bash
clarinet check
```

## Usage Examples

### Register a Product

```clarity
;; Register a new cosmetic product
(contract-call? .GlowProof register-product
  "Hydrating Face Cream"           ;; name
  "NaturalGlow"                    ;; brand
  0x1234567890abcdef...            ;; ingredient-hash (32-byte buffer)
  u15                              ;; ingredient-count
  "ipfs://Qm..."                   ;; ingredients-uri
)
```

### Submit Test Results (Verifier Only)

```clarity
;; Submit test results for a product
(contract-call? .GlowProof submit-test-result
  u0                               ;; product-id
  "Dermatological Safety Test"     ;; test-type
  0xabcdef1234567890...            ;; result-hash
  true                             ;; passed
  "ipfs://Qm..."                   ;; notes-uri
)
```

### Verify a Product (Verifier Only)

```clarity
;; Verify a pending product
(contract-call? .GlowProof verify-product u0)
```

### Issue Certificate (Verifier Only)

```clarity
;; Issue NFT certificate for verified product
(contract-call? .GlowProof issue-certificate
  u0                               ;; product-id
  u52560                           ;; validity-blocks (~1 year at 10 min/block)
  "ipfs://Qm..."                   ;; certificate-uri
)
```

### Query Product Information

```clarity
;; Get product details
(contract-call? .GlowProof get-product u0)

;; Check if product is verified
(contract-call? .GlowProof is-product-verified u0)

;; Verify ingredient hash matches
(contract-call? .GlowProof verify-ingredients u0 0x1234567890abcdef...)

;; Check if certificate is still valid
(contract-call? .GlowProof is-certificate-valid u0)
```

## Contract Functions Documentation

### Administrative Functions

| Function | Access | Description |
|----------|--------|-------------|
| `transfer-ownership(new-owner)` | Owner | Transfer contract ownership to new principal |
| `add-verifier(verifier)` | Owner | Add a new authorized verifier |
| `remove-verifier(verifier)` | Owner | Remove an authorized verifier |

### Product Management

| Function | Access | Description |
|----------|--------|-------------|
| `register-product(name, brand, ingredient-hash, ingredient-count, ingredients-uri)` | Public | Register a new cosmetic product |
| `transfer-product(product-id, new-owner)` | Product Owner | Transfer product ownership |

### Verification Functions

| Function | Access | Description |
|----------|--------|-------------|
| `submit-test-result(product-id, test-type, result-hash, passed, notes-uri)` | Verifier | Submit test results for a product |
| `verify-product(product-id)` | Verifier | Mark product as verified |
| `reject-product(product-id)` | Verifier | Reject a pending product |
| `revoke-verification(product-id)` | Owner/Verifier | Revoke a product's verification |
| `issue-certificate(product-id, validity-blocks, certificate-uri)` | Verifier | Issue NFT certificate |

### Read-Only Functions

| Function | Returns | Description |
|----------|---------|-------------|
| `get-product(product-id)` | Product data | Get product details |
| `get-product-ingredients(product-id)` | Ingredient data | Get product ingredient information |
| `get-test-record(test-id)` | Test record | Get specific test record |
| `get-product-test-ids(product-id)` | List of test IDs | Get all test IDs for a product |
| `get-certificate(cert-id)` | Certificate data | Get certificate details |
| `get-product-certificate(product-id)` | Certificate ID | Get certificate ID for a product |
| `is-certificate-valid(cert-id)` | Boolean | Check if certificate is not expired |
| `verify-ingredients(product-id, hash)` | Boolean | Verify ingredient hash matches |
| `is-verifier(principal)` | Boolean | Check if principal is authorized verifier |
| `get-owner-products(owner)` | List of product IDs | Get all products owned by principal |
| `get-total-products()` | uint | Get total registered products count |
| `get-total-tests()` | uint | Get total test records count |
| `get-total-certificates()` | uint | Get total certificates issued |
| `get-contract-owner()` | principal | Get contract owner address |
| `get-product-status(product-id)` | Optional uint | Get product verification status |
| `is-product-verified(product-id)` | Boolean | Check if product is verified |

## Deployment Guide

### Local Development (Clarinet)

1. Start the Clarinet console:
```bash
cd GlowProof_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL environment.

### Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml` or create a testnet configuration.

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply the deployment:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet first.

2. Generate mainnet deployment plan:
```bash
clarinet deployments generate --mainnet
```

3. Review the deployment plan carefully.

4. Apply the deployment with your configured wallet:
```bash
clarinet deployments apply --mainnet
```

## Testing

Run the test suite using Vitest:

```bash
cd GlowProof_contract
npm test
```

Run tests in watch mode:

```bash
npm run test:watch
```

## Project Structure

```
GlowProof/
├── GlowProof_contract/
│   ├── contracts/
│   │   └── GlowProof.clar       # Main smart contract
│   ├── tests/                    # Test files
│   ├── settings/                 # Deployment configurations
│   ├── Clarinet.toml            # Clarinet configuration
│   ├── package.json             # Node.js dependencies
│   ├── tsconfig.json            # TypeScript configuration
│   └── vitest.config.js         # Vitest test configuration
├── .gitignore
└── README.md
```

## Security Notes

### Access Control
- Contract ownership is transferable but only by the current owner
- Verifier management is restricted to the contract owner
- Product verification, rejection, and certificate issuance require authorized verifier status
- Product transfers are restricted to the product owner
- Verification revocation is limited to contract owner or the original verifier

### Data Integrity
- Ingredient lists are stored as 32-byte cryptographic hashes
- Test results are stored with their corresponding hashes
- Hash verification allows anyone to validate ingredient authenticity
- NFT certificates provide tamper-proof ownership records

### Limitations
- Maximum 50 products per owner (enforced by list size)
- Maximum 20 tests per product (enforced by list size)
- Certificate expiry is block-based, not time-based
- Off-chain data (URIs) requires separate availability guarantees

### Best Practices for Integrators
- Always verify ingredient hashes before trusting product claims
- Check certificate validity before relying on verification status
- Monitor for verification revocation events
- Store ingredient data on decentralized storage (IPFS recommended)
- Implement proper hash generation on the client side using SHA-256 or similar

## License

This project is open source. Please refer to the LICENSE file for details.

## Contributing

Contributions are welcome. Please open an issue to discuss proposed changes before submitting a pull request.

## Support

For questions and support, please open an issue in the GitHub repository.
