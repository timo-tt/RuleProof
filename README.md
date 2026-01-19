# RuleProof

A protocol for on-chain compliance attestation, scoring the effectiveness of regulatory officers using verifiable execution logs.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage Examples](#usage-examples)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

RuleProof is a Clarity smart contract deployed on the Stacks blockchain that enables transparent, verifiable compliance attestation. The protocol allows registered regulatory officers to create compliance attestations for subjects, with each officer's effectiveness tracked through a scoring system. All actions are logged on-chain for full auditability and transparency.

### Key Concepts

- **Regulatory Officers**: Registered entities authorized to create compliance attestations
- **Attestations**: Formal compliance assessments linking an officer, subject, rule, and evidence
- **Execution Logs**: Immutable on-chain records of all attestation activities
- **Effectiveness Scoring**: Dynamic scoring system that tracks officer performance

## Features

### Officer Management
- Register regulatory officers with unique identifiers and names
- Track officer status (Active, Suspended, Revoked)
- Dynamic effectiveness scoring based on attestation accuracy
- Complete history of officer activities

### Compliance Attestations
- Create verifiable compliance attestations with evidence hashes
- Support for multiple compliance results (Compliant, Non-Compliant, Pending Review)
- Link attestations to specific regulatory rules
- Prevent self-attestation to maintain integrity

### Verification System
- Contract owner can verify attestation validity
- Automatic score adjustments based on verification outcomes
- Transparent scoring algorithm with defined increments and decrements

### Audit Trail
- Complete execution logs for all attestation activities
- Block height timestamps for temporal verification
- Immutable record of all compliance decisions

### Query Capabilities
- Retrieve officer details and effectiveness ratings
- Query attestations by ID, officer, or subject
- Access compliance history for any subject
- Get most recent compliance status for subjects

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Max Score | 1000 |
| Min Score | 0 |
| Initial Score | 500 |
| Score Increment | +10 (per valid attestation) |
| Score Decrement | -15 (per invalid attestation) |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-OFFICER-NOT-FOUND | Specified officer does not exist |
| u102 | ERR-OFFICER-ALREADY-EXISTS | Officer already registered |
| u103 | ERR-ATTESTATION-NOT-FOUND | Specified attestation does not exist |
| u104 | ERR-INVALID-SCORE | Score value out of valid range |
| u105 | ERR-INVALID-STATUS | Invalid status code provided |
| u106 | ERR-OFFICER-NOT-ACTIVE | Officer is not in active status |
| u107 | ERR-SELF-ATTESTATION | Officers cannot attest themselves |
| u108 | ERR-LOG-NOT-FOUND | Specified log entry does not exist |

### Status Codes

| Code | Constant | Description |
|------|----------|-------------|
| u1 | STATUS-ACTIVE | Officer is active and can create attestations |
| u2 | STATUS-SUSPENDED | Officer is temporarily suspended |
| u3 | STATUS-REVOKED | Officer credentials permanently revoked |

### Attestation Results

| Code | Constant | Description |
|------|----------|-------------|
| u1 | RESULT-COMPLIANT | Subject meets compliance requirements |
| u2 | RESULT-NON-COMPLIANT | Subject fails compliance requirements |
| u3 | RESULT-PENDING-REVIEW | Compliance status under review |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/cli) (for deployment)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/RuleProof.git
cd RuleProof
```

2. Install dependencies:
```bash
cd RuleProof_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Start local development console:
```bash
clarinet console
```

## Usage Examples

### Register a Regulatory Officer

Only the contract owner can register new officers:

```clarity
(contract-call? .RuleProof register-officer
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "John Smith Compliance Officer")
```

### Create a Compliance Attestation

Active officers can create attestations for subjects:

```clarity
(contract-call? .RuleProof create-attestation
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG  ;; subject
    u1                                             ;; result (COMPLIANT)
    "KYC-2024-001"                                 ;; rule-id
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; evidence-hash
    "Annual KYC verification completed successfully")  ;; notes
```

### Verify an Attestation

Contract owner verifies attestation accuracy:

```clarity
;; Mark attestation as valid (increases officer score)
(contract-call? .RuleProof verify-attestation u1 true)

;; Mark attestation as invalid (decreases officer score)
(contract-call? .RuleProof verify-attestation u1 false)
```

### Update Officer Status

Suspend or revoke an officer:

```clarity
;; Suspend an officer (u2 = STATUS-SUSPENDED)
(contract-call? .RuleProof update-officer-status
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u2)

;; Reactivate an officer (u1 = STATUS-ACTIVE)
(contract-call? .RuleProof update-officer-status
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u1)
```

### Query Officer Information

```clarity
;; Get full officer details
(contract-call? .RuleProof get-officer
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get officer score only
(contract-call? .RuleProof get-officer-score
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get officer effectiveness percentage
(contract-call? .RuleProof get-officer-effectiveness
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Query Compliance Status

```clarity
;; Get latest compliance status for a subject
(contract-call? .RuleProof get-subject-compliance-status
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)

;; Get attestation count for a subject
(contract-call? .RuleProof get-subject-attestation-count
    'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description | Access |
|----------|------------|-------------|--------|
| `register-officer` | `officer: principal, name: string-ascii(64)` | Register a new regulatory officer | Owner only |
| `update-officer-status` | `officer: principal, new-status: uint` | Update officer status (active/suspended/revoked) | Owner only |
| `create-attestation` | `subject: principal, result: uint, rule-id: string-ascii(32), evidence-hash: buff(32), notes: string-ascii(256)` | Create a new compliance attestation | Active officers |
| `verify-attestation` | `attestation-id: uint, is-valid: bool` | Verify an attestation and adjust officer score | Owner only |
| `transfer-ownership` | `new-owner: principal` | Transfer contract ownership | Owner only |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-officer` | `officer: principal` | `optional officer-data` | Get complete officer information |
| `get-officer-score` | `officer: principal` | `response uint` | Get officer's current score |
| `get-officer-effectiveness` | `officer: principal` | `response uint` | Get officer's effectiveness percentage |
| `get-attestation` | `attestation-id: uint` | `optional attestation-data` | Get attestation details |
| `get-execution-log` | `log-id: uint` | `optional log-data` | Get execution log entry |
| `get-total-attestations` | none | `uint` | Get total attestation count |
| `get-total-logs` | none | `uint` | Get total execution log count |
| `get-contract-owner` | none | `principal` | Get current contract owner |
| `is-active-officer` | `officer: principal` | `bool` | Check if officer is active |
| `get-officer-attestation-at-index` | `officer: principal, index: uint` | `optional uint` | Get attestation ID by officer index |
| `get-officer-attestation-count` | `officer: principal` | `uint` | Get number of attestations by officer |
| `get-subject-attestation-at-index` | `subject: principal, index: uint` | `optional uint` | Get attestation ID by subject index |
| `get-subject-attestation-count` | `subject: principal` | `uint` | Get number of attestations for subject |
| `get-subject-compliance-status` | `subject: principal` | `response optional uint` | Get most recent compliance result |

## Data Structures

### Officer Record

```clarity
{
    name: (string-ascii 64),           ;; Officer's display name
    status: uint,                       ;; Current status (1=Active, 2=Suspended, 3=Revoked)
    score: uint,                        ;; Effectiveness score (0-1000)
    total-attestations: uint,           ;; Total attestations created
    successful-attestations: uint,      ;; Verified valid attestations
    registered-at: uint,                ;; Block height of registration
    last-active: uint                   ;; Block height of last activity
}
```

### Attestation Record

```clarity
{
    officer: principal,                 ;; Officer who created the attestation
    subject: principal,                 ;; Subject being attested
    result: uint,                       ;; Compliance result code
    rule-id: (string-ascii 32),         ;; Regulatory rule identifier
    evidence-hash: (buff 32),           ;; SHA-256 hash of evidence
    timestamp: uint,                    ;; Block height at creation
    notes: (string-ascii 256)           ;; Additional notes
}
```

### Execution Log Record

```clarity
{
    attestation-id: uint,               ;; Related attestation ID
    officer: principal,                 ;; Officer who performed action
    action: (string-ascii 32),          ;; Action type identifier
    details: (string-ascii 256),        ;; Action details
    timestamp: uint,                    ;; Block height timestamp
    block-height: uint                  ;; Block height for verification
}
```

## Deployment Guide

### Local Development (Devnet)

1. Start the Clarinet console:
```bash
cd RuleProof_contract
clarinet console
```

2. Deploy contracts automatically in the console environment.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply deployment:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment fees

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Apply deployment:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment

1. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co)

2. Test basic functionality with read-only calls

3. Register initial regulatory officers

4. Consider transferring ownership to a multisig for production

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive access to register officers, update statuses, verify attestations, and transfer ownership
- **Active Officers**: Can only create attestations for subjects other than themselves
- **Public Access**: Read-only functions are accessible to anyone

### Design Considerations

1. **Self-Attestation Prevention**: Officers cannot create attestations for themselves, preventing conflicts of interest

2. **Status Verification**: Only active officers can create attestations; suspended or revoked officers are blocked

3. **Immutable Logs**: All attestation activities are permanently logged on-chain for auditability

4. **Score Boundaries**: Officer scores are bounded between 0 and 1000 to prevent overflow/underflow

5. **Asymmetric Scoring**: Invalid attestations penalize more (-15) than valid ones reward (+10), incentivizing accuracy

### Recommendations

1. **Ownership Transfer**: For production deployments, consider transferring ownership to a multisig contract

2. **Evidence Storage**: Store actual evidence off-chain; only the SHA-256 hash is stored on-chain

3. **Rule ID Standards**: Establish clear naming conventions for rule IDs across your organization

4. **Regular Audits**: Periodically review officer scores and attestation patterns for anomalies

5. **Backup Owner**: Implement a recovery mechanism or backup owner for emergencies

### Known Limitations

- No pagination for bulk queries; iterate using index-based functions
- Evidence hash verification must be performed off-chain
- Officer removal is permanent (revoked status cannot be changed back to active by design)

## License

This project is open source. See the LICENSE file for details.

---

Built on the Stacks blockchain using the Clarity smart contract language.
