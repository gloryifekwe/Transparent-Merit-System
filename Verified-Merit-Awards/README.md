# Merit-Based Scholarship Distribution Platform Contract

A transparent blockchain-based system for administering skill-based academic scholarships built on the Stacks blockchain using Clarity smart contracts.

## Overview

This smart contract provides a decentralized platform where scholarship program creators can define funding opportunities with specific competency requirements, authorized evaluators can verify student skills through immutable certifications, and qualified students can apply for and receive awards based on verifiable merit criteria.

## Core Features

### Scholarship Program Management
- Create scholarship programs with customizable eligibility requirements
- Define required skills, proficiency levels, and award amounts
- Set application deadlines and maximum recipient limits
- Track recipient counts and program status

### Skill Competency System
- Register new skill competencies with assessment criteria
- Define evaluation standards for each competency
- Maintain a catalog of verifiable skills

### Certification and Verification
- Authorized evaluators issue skill certifications to students
- Each certification includes proficiency scores and verification evidence
- Immutable record of certifications on-chain

### Application and Award Process
- Students submit applications with demonstrated skills
- Automated eligibility verification based on certifications
- Transparent award distribution to qualified recipients
- Payment tracking with transaction references

## Architecture

### Data Structures

**Scholarship Programs**
- Program identification and metadata
- Award amount and recipient limits
- Application deadlines and skill requirements
- Program administrator and status

**Skill Competencies**
- Competency identification and descriptions
- Assessment criteria and standards
- Active status and creator information

**Skill Certifications**
- Student-competency mappings
- Proficiency scores and verification details
- Evaluator information and evidence hashes

**Scholarship Applications**
- Applicant-program mappings
- Application status and submission details
- Demonstrated skills and supporting evidence

**Scholarship Disbursements**
- Recipient-program award records
- Payment status and transaction references
- Award amounts and distribution timestamps

**Evaluator Authorizations**
- Evaluator-competency authorization mappings
- Authorization status and timestamps

## Functions

### Read-Only Functions

**fetch-scholarship-program**
```clarity
(fetch-scholarship-program (program-id uint))
```
Retrieves complete scholarship program information.

**fetch-skill-competency**
```clarity
(fetch-skill-competency (competency-id uint))
```
Retrieves skill competency definition and details.

**fetch-skill-certification**
```clarity
(fetch-skill-certification (student-wallet principal) (competency-id uint))
```
Retrieves student certification for a specific skill.

**fetch-scholarship-application**
```clarity
(fetch-scholarship-application (applicant-wallet principal) (program-id uint))
```
Retrieves scholarship application details.

**fetch-scholarship-disbursement**
```clarity
(fetch-scholarship-disbursement (recipient-wallet principal) (program-id uint))
```
Retrieves scholarship award distribution record.

**verify-evaluator-authorization**
```clarity
(verify-evaluator-authorization (evaluator-wallet principal) (competency-id uint))
```
Checks if an evaluator is authorized to certify a specific skill.

**evaluate-applicant-eligibility**
```clarity
(evaluate-applicant-eligibility (applicant-wallet principal) (program-id uint))
```
Determines if an applicant meets all program eligibility criteria.

### Public Functions

**establish-scholarship-program**
```clarity
(establish-scholarship-program 
    (program-title (string-ascii 100))
    (program-description (string-ascii 500))
    (award-amount uint)
    (recipient-limit uint)
    (deadline-block uint)
    (required-skills (list 10 uint))
    (proficiency-threshold uint))
```
Creates a new scholarship program. Requires admin privileges.

**register-skill-competency**
```clarity
(register-skill-competency 
    (skill-title (string-ascii 50))
    (skill-description (string-ascii 200))
    (assessment-standards (string-ascii 300)))
```
Registers a new skill competency. Requires admin privileges.

**issue-skill-certification**
```clarity
(issue-skill-certification 
    (student-wallet principal)
    (competency-id uint)
    (proficiency-level uint)
    (verification-hash (string-ascii 64)))
```
Issues a skill certification to a student. Requires evaluator authorization.

**submit-scholarship-application**
```clarity
(submit-scholarship-application 
    (program-id uint)
    (demonstrated-skills (list 10 uint))
    (evidence-hashes (list 10 (string-ascii 64))))
```
Submits a scholarship application. Requires meeting eligibility criteria.

**distribute-scholarship-award**
```clarity
(distribute-scholarship-award (recipient-wallet principal) (program-id uint))
```
Distributes a scholarship award to an eligible recipient. Requires admin or program administrator privileges.

**grant-evaluator-authorization**
```clarity
(grant-evaluator-authorization (evaluator-wallet principal) (competency-id uint))
```
Authorizes an evaluator to certify a specific skill. Requires contract owner privileges.

**deactivate-scholarship-program**
```clarity
(deactivate-scholarship-program (program-id uint))
```
Deactivates a scholarship program. Requires admin or program administrator privileges.

**record-payment-completion**
```clarity
(record-payment-completion 
    (recipient-wallet principal) 
    (program-id uint) 
    (transaction-hash (string-ascii 64)))
```
Records payment completion with transaction reference. Requires admin or program administrator privileges.

## Error Codes

- `u100` - Unauthorized access
- `u101` - Scholarship program not found
- `u102` - Skill competency not found
- `u103` - Maximum awards distributed
- `u104` - Application already submitted
- `u105` - Application not found
- `u106` - Invalid input parameters
- `u107` - Scholarship program inactive
- `u108` - Recipient previously awarded
- `u109` - Skill certification missing
- `u110` - Application deadline passed
- `u111` - Applicant not eligible
- `u112` - Evaluator not authorized

## Access Control

### Contract Owner
The deployer of the contract has platform-wide administrative privileges, including:
- Creating scholarship programs
- Registering skill competencies
- Granting evaluator authorizations
- Distributing awards across all programs

### Program Administrators
Each scholarship program has a designated administrator who can:
- Deactivate their program
- Distribute awards for their program
- Record payment completions for their program

### Authorized Evaluators
Evaluators granted authorization for specific competencies can:
- Issue skill certifications for their authorized competencies

### Students
Any user can:
- Submit scholarship applications if they meet eligibility requirements
- View their certifications and applications

## Validation Rules

### Input Validation
- Program titles must be non-empty and up to 100 characters
- Descriptions must be non-empty and up to 500 characters
- Skill lists must contain 1-10 entries
- Evidence hash lists must contain 1-10 entries
- Award amounts must be greater than zero
- Recipient limits must be greater than zero
- Proficiency thresholds must be greater than zero
- Deadlines must be in the future

### Business Logic Validation
- Programs must be active to accept applications
- Applications must be submitted before deadline
- Students can only apply once per program
- Students can only receive one award per program
- Programs cannot distribute more awards than their maximum
- Applicants must have all required skill certifications
- Certifications must meet minimum proficiency requirements

## Usage Examples

### Creating a Scholarship Program
```clarity
(contract-call? .scholarship-platform establish-scholarship-program
    "Computer Science Excellence Scholarship"
    "Annual scholarship for students demonstrating exceptional computer science skills"
    u50000000
    u10
    u100000
    (list u1 u2 u3)
    u80)
```

### Registering a Skill
```clarity
(contract-call? .scholarship-platform register-skill-competency
    "Advanced Data Structures"
    "Proficiency in implementing and analyzing complex data structures"
    "Students must demonstrate understanding of trees, graphs, heaps, and hash tables")
```

### Issuing a Certification
```clarity
(contract-call? .scholarship-platform issue-skill-certification
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    u1
    u85
    "abc123def456...")
```

### Submitting an Application
```clarity
(contract-call? .scholarship-platform submit-scholarship-application
    u1
    (list u1 u2 u3)
    (list "evidence1..." "evidence2..." "evidence3..."))
```

## Security Considerations

- All administrative functions are protected by access control checks
- Evaluators must be explicitly authorized before issuing certifications
- Students cannot apply multiple times to the same program
- Recipients cannot receive duplicate awards from the same program
- All certifications are permanently recorded on-chain
- Program deadlines are enforced at the blockchain level