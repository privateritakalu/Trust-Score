# Skill Verification Credential System Contract

A decentralized platform for issuing, managing, and verifying professional skill credentials as blockchain-based micro-credentials on the Stacks blockchain.

## Overview

This smart contract provides a complete infrastructure for creating and managing verifiable skill credentials. It enables authorized organizations to issue blockchain-based certificates that prove professional competencies, with built-in verification mechanisms and credential lifecycle management.

## Key Features

- Decentralized credential issuance by authorized organizations
- Immutable record of professional skills and competencies
- Real-time credential verification without centralized databases
- Automatic expiration handling for time-sensitive credentials
- Revocation capabilities for compromised or invalid credentials
- Issuer reputation tracking and management
- Fee-based platform sustainability model

## Contract Constants

### Error Codes
- `ERR-UNAUTHORIZED-ACCESS (u100)`: Caller lacks required permissions
- `ERR-CREDENTIAL-NOT-FOUND (u101)`: Credential ID does not exist
- `ERR-CREDENTIAL-ALREADY-EXISTS (u102)`: Duplicate credential detected
- `ERR-INVALID-CREDENTIAL-DATA (u103)`: Invalid credential parameters
- `ERR-CREDENTIAL-EXPIRED (u104)`: Credential has passed expiration date
- `ERR-ISSUER-NOT-AUTHORIZED (u105)`: Issuer not authorized to issue credentials
- `ERR-CREDENTIAL-REVOKED (u106)`: Credential has been revoked
- `ERR-INVALID-DURATION (u107)`: Invalid validity period specified
- `ERR-INSUFFICIENT-PAYMENT (u108)`: Insufficient funds for platform fee
- `ERR-ISSUER-ALREADY-REGISTERED (u109)`: Issuer already registered
- `ERR-ISSUER-NOT-REGISTERED (u110)`: Issuer not found in registry
- `ERR-INVALID-PRINCIPAL (u111)`: Invalid principal address
- `ERR-INVALID-ID (u112)`: Invalid credential identifier

### Configuration
- `credential-issuance-fee`: 1,000,000 microSTX (1 STX) per credential
- `maximum-credential-identifier`: 999,999,999
- `maximum-reputation-points`: 1,000

### Status Indicators
- `status-valid (u1)`: Active and valid credential
- `status-time-expired (u2)`: Expired credential
- `status-manually-revoked (u3)`: Manually revoked credential

## Data Structures

### Credential Records
Stores comprehensive information about each credential:
- `credential-holder`: Address of the credential recipient
- `credential-issuer`: Address of the issuing organization
- `skill-title`: Name of the skill (max 100 characters)
- `skill-domain`: Category or field (max 50 characters)
- `proficiency-level`: Skill level (1-5 scale)
- `issuance-timestamp`: When credential was issued
- `expiration-timestamp`: When credential expires
- `content-hash`: Content verification hash (64 characters)
- `current-status`: Current validity status
- `total-verifications`: Number of verification checks performed

### Issuer Registry
Tracks authorized credential issuers:
- `organization-name`: Name of issuing organization
- `enrollment-timestamp`: Registration date
- `total-credentials-issued`: Number of credentials issued
- `trust-score`: Reputation score (0-1000)
- `active-status`: Whether issuer can currently issue credentials

## Public Functions

### Issuer Management

#### `enroll-credential-issuer`
Registers a new organization as an authorized credential issuer.

**Parameters:**
- `organization-name` (string-ascii 100): Name of the organization

**Returns:** `(ok bool)` on success

**Requirements:**
- Organization name must not be empty
- Issuer cannot already be registered
- Caller must be a valid principal

**Example:**
```clarity
(contract-call? .credential-system enroll-credential-issuer "Tech Academy Inc")
```

### Credential Operations

#### `create-skill-credential`
Issues a new skill credential to a recipient.

**Parameters:**
- `recipient-address` (principal): Address receiving the credential
- `skill-title` (string-ascii 100): Name of the skill
- `skill-domain` (string-ascii 50): Category or domain
- `proficiency-level` (uint): Skill level (1-5)
- `validity-period-days` (uint): Days until expiration (1-3650)
- `content-hash` (string-ascii 64): Content verification hash

**Returns:** `(ok uint)` with new credential ID on success

**Requirements:**
- Caller must be a registered and active issuer
- Recipient must be a valid principal
- All text fields must be non-empty
- Proficiency level must be between 1 and 5
- Validity period must be between 1 and 3650 days
- Caller must have sufficient balance for platform fee

**Example:**
```clarity
(contract-call? .credential-system create-skill-credential
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  "Smart Contract Development"
  "Blockchain"
  u4
  u365
  "a1b2c3d4e5f6...")
```

#### `authenticate-credential`
Verifies a credential and records the verification event.

**Parameters:**
- `credential-identifier` (uint): ID of credential to verify

**Returns:** `(ok {is-valid, recipient, issuer, skill-name, competency-level, issue-date, expiry-date})` on success

**Requirements:**
- Credential must exist
- Credential must not be revoked
- Credential must not be expired

**Example:**
```clarity
(contract-call? .credential-system authenticate-credential u1)
```

#### `invalidate-credential`
Revokes a previously issued credential.

**Parameters:**
- `credential-identifier` (uint): ID of credential to revoke

**Returns:** `(ok bool)` on success

**Requirements:**
- Caller must be the original issuer or contract administrator
- Credential must exist and not already be revoked

**Example:**
```clarity
(contract-call? .credential-system invalidate-credential u1)
```

### Administrative Functions

#### `suspend-issuer-authority`
Deactivates an issuer's ability to issue new credentials.

**Parameters:**
- `issuer-address` (principal): Address of issuer to suspend

**Returns:** `(ok bool)` on success

**Requirements:**
- Caller must be contract administrator
- Issuer must be registered

**Example:**
```clarity
(contract-call? .credential-system suspend-issuer-authority 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### `adjust-issuer-trust-score`
Updates an issuer's reputation score.

**Parameters:**
- `issuer-address` (principal): Address of issuer
- `updated-score` (uint): New trust score (0-1000)

**Returns:** `(ok bool)` on success

**Requirements:**
- Caller must be contract administrator
- Score must be between 0 and 1000
- Issuer must be registered

**Example:**
```clarity
(contract-call? .credential-system adjust-issuer-trust-score 
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u850)
```

## Read-Only Functions

### `fetch-credential-data`
Retrieves complete information about a credential.

**Parameters:**
- `credential-identifier` (uint): Credential ID

**Returns:** Optional credential record

### `verify-credential-ownership`
Checks if a specific address owns a credential.

**Parameters:**
- `user-address` (principal): Address to check
- `credential-identifier` (uint): Credential ID

**Returns:** `bool` indicating ownership

### `fetch-issuer-profile`
Retrieves information about a registered issuer.

**Parameters:**
- `issuer-address` (principal): Issuer address

**Returns:** Optional issuer profile

### `get-total-credentials-issued`
Returns the total number of credentials issued on the platform.

**Returns:** `uint` count of credentials

### `get-total-platform-revenue`
Returns cumulative platform fees collected.

**Returns:** `uint` total fees in microSTX

### `query-credential-validity`
Checks if a credential is currently valid without recording verification.

**Parameters:**
- `credential-identifier` (uint): Credential ID

**Returns:** `bool` indicating validity status

## Usage Workflow

### For Organizations (Issuers)

1. Register as an authorized issuer using `enroll-credential-issuer`
2. Issue credentials to recipients using `create-skill-credential`
3. Monitor issued credentials and revoke if necessary using `invalidate-credential`

### For Credential Holders

1. Receive credential ID from issuing organization
2. Share credential ID with employers or verifiers
3. Monitor credential status and expiration dates

### For Verifiers

1. Request credential ID from credential holder
2. Verify credential using `authenticate-credential` or `query-credential-validity`
3. Review credential details including issuer, skill, and expiration date

## Security Considerations

- All credentials are immutable once issued; only status can be changed
- Issuers can only revoke their own credentials; administrators can revoke any credential
- Platform fees prevent spam and ensure sustainable operation
- Trust scores enable reputation-based issuer evaluation
- Expired credentials cannot be verified as valid

## Platform Economics

- Each credential issuance costs 1 STX
- Fees are transferred to the contract administrator
- No fees for verification or read-only operations
- Revenue tracking enables transparent platform economics