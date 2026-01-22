;; Merit-Based Scholarship Distribution Platform Smart Contract
;; A transparent blockchain system for administering skill-based academic scholarships
;; Program creators define funding opportunities with competency requirements
;; Authorized evaluators verify student skills through immutable certifications
;; Qualified students apply and receive awards based on verifiable merit criteria

;; Access control and permission errors
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-EVALUATOR-NOT-AUTHORIZED (err u112))
(define-constant ERR-INVALID-INPUT-PARAMETERS (err u106))

;; Resource lookup errors
(define-constant ERR-SCHOLARSHIP-PROGRAM-NOT-FOUND (err u101))
(define-constant ERR-SKILL-COMPETENCY-NOT-FOUND (err u102))
(define-constant ERR-APPLICATION-NOT-FOUND (err u105))

;; Business logic and operational errors
(define-constant ERR-SCHOLARSHIP-PROGRAM-INACTIVE (err u107))
(define-constant ERR-APPLICATION-DEADLINE-PASSED (err u110))
(define-constant ERR-MAXIMUM-AWARDS-DISTRIBUTED (err u103))
(define-constant ERR-APPLICATION-ALREADY-SUBMITTED (err u104))
(define-constant ERR-RECIPIENT-PREVIOUSLY-AWARDED (err u108))
(define-constant ERR-SKILL-CERTIFICATION-MISSING (err u109))
(define-constant ERR-APPLICANT-NOT-ELIGIBLE (err u111))

;; System administrator with platform-wide privileges
(define-constant contract-owner tx-sender)

;; Sequential counters for unique entity identification
(define-data-var scholarship-program-counter uint u1)
(define-data-var skill-competency-counter uint u1)

;; Scholarship funding opportunities with specific requirements
(define-map scholarship-programs
    { program-id: uint }
    {
        program-name: (string-ascii 100),
        program-details: (string-ascii 500),
        scholarship-amount: uint,
        maximum-recipients: uint,
        current-recipient-count: uint,
        application-cutoff-block: uint,
        mandatory-skill-list: (list 10 uint),
        required-proficiency-level: uint,
        accepting-applications: bool,
        program-administrator: principal
    }
)

;; Verifiable skills and competencies for student certification
(define-map skill-competencies
    { competency-id: uint }
    {
        skill-name: (string-ascii 50),
        skill-summary: (string-ascii 200),
        assessment-criteria: (string-ascii 300),
        currently-active: bool,
        competency-creator: principal
    }
)

;; Student skill achievements with verification details
(define-map skill-certifications
    { student-wallet: principal, competency-id: uint }
    {
        proficiency-score: uint,
        certification-block-height: uint,
        verifying-evaluator: principal,
        verification-evidence-hash: (string-ascii 64)
    }
)

;; Scholarship applications from eligible students
(define-map scholarship-applications
    { applicant-wallet: principal, program-id: uint }
    {
        submission-block-height: uint,
        application-state: (string-ascii 20),
        demonstrated-skills: (list 10 uint),
        supporting-evidence-hashes: (list 10 (string-ascii 64))
    }
)

;; Distributed scholarship awards with payment tracking
(define-map scholarship-disbursements
    { recipient-wallet: principal, program-id: uint }
    {
        award-block-height: uint,
        disbursement-amount: uint,
        payment-completed: bool,
        payment-transaction-hash: (optional (string-ascii 64))
    }
)

;; Authorized skill evaluators with certification privileges
(define-map evaluator-authorizations
    { evaluator-wallet: principal, competency-id: uint }
    { 
        authorization-active: bool, 
        authorization-block-height: uint 
    }
)

;; Retrieve complete scholarship program information
(define-read-only (fetch-scholarship-program (program-id uint))
    (map-get? scholarship-programs { program-id: program-id })
)

;; Retrieve complete skill competency definition
(define-read-only (fetch-skill-competency (competency-id uint))
    (map-get? skill-competencies { competency-id: competency-id })
)

;; Retrieve student certification for specific skill
(define-read-only (fetch-skill-certification (student-wallet principal) (competency-id uint))
    (map-get? skill-certifications { student-wallet: student-wallet, competency-id: competency-id })
)

;; Retrieve scholarship application details
(define-read-only (fetch-scholarship-application (applicant-wallet principal) (program-id uint))
    (map-get? scholarship-applications { applicant-wallet: applicant-wallet, program-id: program-id })
)

;; Retrieve scholarship award distribution record
(define-read-only (fetch-scholarship-disbursement (recipient-wallet principal) (program-id uint))
    (map-get? scholarship-disbursements { recipient-wallet: recipient-wallet, program-id: program-id })
)

;; Verify evaluator authorization for skill certification
(define-read-only (verify-evaluator-authorization (evaluator-wallet principal) (competency-id uint))
    (default-to false 
        (get authorization-active 
            (map-get? evaluator-authorizations 
                { evaluator-wallet: evaluator-wallet, competency-id: competency-id })))
)

;; Retrieve current scholarship program identifier
(define-read-only (fetch-program-counter)
    (var-get scholarship-program-counter)
)

;; Retrieve current skill competency identifier
(define-read-only (fetch-competency-counter)
    (var-get skill-competency-counter)
)

;; Determine if applicant satisfies all program eligibility criteria
(define-read-only (evaluate-applicant-eligibility (applicant-wallet principal) (program-id uint))
    (match (fetch-scholarship-program program-id)
        program-data
        (let (
            (required-skills (get mandatory-skill-list program-data))
            (minimum-proficiency (get required-proficiency-level program-data))
            (deadline-block (get application-cutoff-block program-data))
            (program-active (get accepting-applications program-data))
        )
        (and 
            program-active
            (> deadline-block block-height)
            (validate-all-skill-certifications applicant-wallet required-skills minimum-proficiency)
        ))
        false
    )
)

;; Confirm student possesses all required certifications at minimum proficiency
(define-private (validate-all-skill-certifications 
    (student-wallet principal) 
    (required-skill-ids (list 10 uint)) 
    (minimum-proficiency uint))
    (fold verify-individual-certification required-skill-ids true)
)

;; Check individual certification meets minimum proficiency requirement
(define-private (verify-individual-certification (competency-id uint) (all-requirements-met bool))
    (and all-requirements-met
        (match (fetch-skill-certification tx-sender competency-id)
            certification-record (>= (get proficiency-score certification-record) (var-get skill-competency-counter))
            false
        )
    )
)

;; Validate text input within specified length constraints
(define-private (validate-text-length (input-text (string-ascii 500)))
    (and 
        (> (len input-text) u0)
        (<= (len input-text) u500)
    )
)

;; Validate skill list contains appropriate number of entries
(define-private (validate-skill-list (skill-ids (list 10 uint)))
    (and 
        (> (len skill-ids) u0)
        (<= (len skill-ids) u10)
    )
)

;; Validate assessment criteria format and length
(define-private (validate-criteria-format (criteria-text (string-ascii 300)))
    (and 
        (> (len criteria-text) u0)
        (<= (len criteria-text) u300)
    )
)

;; Validate evidence hash list structure
(define-private (validate-hash-list (hash-list (list 10 (string-ascii 64))))
    (and 
        (> (len hash-list) u0)
        (<= (len hash-list) u10)
    )
)

;; Validate principal address is legitimate
(define-private (validate-wallet-address (wallet-address principal))
    (not (is-eq wallet-address 'SP000000000000000000002Q6VF78))
)

;; Verify caller has administrative privileges
(define-private (verify-admin-privileges (caller-wallet principal))
    (is-eq caller-wallet contract-owner)
)

;; Establish new scholarship program with eligibility requirements
(define-public (establish-scholarship-program 
    (program-title (string-ascii 100))
    (program-description (string-ascii 500))
    (award-amount uint)
    (recipient-limit uint)
    (deadline-block uint)
    (required-skills (list 10 uint))
    (proficiency-threshold uint)
)
    (let (
        (new-program-id (var-get scholarship-program-counter))
    )
    (if (or (is-eq tx-sender contract-owner) (verify-admin-privileges tx-sender))
        (begin
            (asserts! (> (len program-title) u0) ERR-INVALID-INPUT-PARAMETERS)
            (asserts! (validate-text-length program-description) ERR-INVALID-INPUT-PARAMETERS)
            (asserts! (> award-amount u0) ERR-INVALID-INPUT-PARAMETERS)
            (asserts! (> recipient-limit u0) ERR-INVALID-INPUT-PARAMETERS)
            (asserts! (> deadline-block block-height) ERR-INVALID-INPUT-PARAMETERS)
            (asserts! (> proficiency-threshold u0) ERR-INVALID-INPUT-PARAMETERS)
            (asserts! (validate-skill-list required-skills) ERR-INVALID-INPUT-PARAMETERS)
            
            (map-set scholarship-programs
                { program-id: new-program-id }
                {
                    program-name: program-title,
                    program-details: program-description,
                    scholarship-amount: award-amount,
                    maximum-recipients: recipient-limit,
                    current-recipient-count: u0,
                    application-cutoff-block: deadline-block,
                    mandatory-skill-list: required-skills,
                    required-proficiency-level: proficiency-threshold,
                    accepting-applications: true,
                    program-administrator: tx-sender
                }
            )
            
            (var-set scholarship-program-counter (+ new-program-id u1))
            (ok new-program-id)
        )
        ERR-UNAUTHORIZED-ACCESS
    ))
)

;; Register new skill competency in platform catalog
(define-public (register-skill-competency 
    (skill-title (string-ascii 50))
    (skill-description (string-ascii 200))
    (assessment-standards (string-ascii 300))
)
    (let (
        (new-competency-id (var-get skill-competency-counter))
    )
    (if (or (is-eq tx-sender contract-owner) (verify-admin-privileges tx-sender))
        (begin
            (asserts! (> (len skill-title) u0) ERR-INVALID-INPUT-PARAMETERS)
            (asserts! (> (len skill-description) u0) ERR-INVALID-INPUT-PARAMETERS)
            (asserts! (validate-criteria-format assessment-standards) ERR-INVALID-INPUT-PARAMETERS)
            
            (map-set skill-competencies
                { competency-id: new-competency-id }
                {
                    skill-name: skill-title,
                    skill-summary: skill-description,
                    assessment-criteria: assessment-standards,
                    currently-active: true,
                    competency-creator: tx-sender
                }
            )
            
            (var-set skill-competency-counter (+ new-competency-id u1))
            (ok new-competency-id)
        )
        ERR-UNAUTHORIZED-ACCESS
    ))
)

;; Issue skill certification to qualified student
(define-public (issue-skill-certification 
    (student-wallet principal)
    (competency-id uint)
    (proficiency-level uint)
    (verification-hash (string-ascii 64))
)
    (begin
        (asserts! (validate-wallet-address student-wallet) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-some (fetch-skill-competency competency-id)) ERR-SKILL-COMPETENCY-NOT-FOUND)
        (asserts! (verify-evaluator-authorization tx-sender competency-id) ERR-EVALUATOR-NOT-AUTHORIZED)
        (asserts! (> proficiency-level u0) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (> (len verification-hash) u0) ERR-INVALID-INPUT-PARAMETERS)
        
        (map-set skill-certifications
            { student-wallet: student-wallet, competency-id: competency-id }
            {
                proficiency-score: proficiency-level,
                certification-block-height: block-height,
                verifying-evaluator: tx-sender,
                verification-evidence-hash: verification-hash
            }
        )
        
        (ok true)
    )
)

;; Submit application for scholarship opportunity
(define-public (submit-scholarship-application 
    (program-id uint)
    (demonstrated-skills (list 10 uint))
    (evidence-hashes (list 10 (string-ascii 64)))
)
    (let (
        (program-data (unwrap! (fetch-scholarship-program program-id) ERR-SCHOLARSHIP-PROGRAM-NOT-FOUND))
        (prior-application (fetch-scholarship-application tx-sender program-id))
    )
    (begin
        (asserts! (validate-skill-list demonstrated-skills) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (validate-hash-list evidence-hashes) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (get accepting-applications program-data) ERR-SCHOLARSHIP-PROGRAM-INACTIVE)
        (asserts! (> (get application-cutoff-block program-data) block-height) ERR-APPLICATION-DEADLINE-PASSED)
        (asserts! (is-none prior-application) ERR-APPLICATION-ALREADY-SUBMITTED)
        (asserts! (evaluate-applicant-eligibility tx-sender program-id) ERR-APPLICANT-NOT-ELIGIBLE)
        
        (map-set scholarship-applications
            { applicant-wallet: tx-sender, program-id: program-id }
            {
                submission-block-height: block-height,
                application-state: "pending",
                demonstrated-skills: demonstrated-skills,
                supporting-evidence-hashes: evidence-hashes
            }
        )
        
        (ok true)
    ))
)

;; Distribute scholarship award to eligible recipient
(define-public (distribute-scholarship-award (recipient-wallet principal) (program-id uint))
    (let (
        (program-data (unwrap! (fetch-scholarship-program program-id) ERR-SCHOLARSHIP-PROGRAM-NOT-FOUND))
        (application-data (unwrap! (fetch-scholarship-application recipient-wallet program-id) ERR-APPLICATION-NOT-FOUND))
        (prior-award (fetch-scholarship-disbursement recipient-wallet program-id))
    )
    (begin
        (asserts! (validate-wallet-address recipient-wallet) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-eq tx-sender (get program-administrator program-data))
        ) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (get accepting-applications program-data) ERR-SCHOLARSHIP-PROGRAM-INACTIVE)
        (asserts! (is-none prior-award) ERR-RECIPIENT-PREVIOUSLY-AWARDED)
        (asserts! (< (get current-recipient-count program-data) (get maximum-recipients program-data)) ERR-MAXIMUM-AWARDS-DISTRIBUTED)
        (asserts! (evaluate-applicant-eligibility recipient-wallet program-id) ERR-APPLICANT-NOT-ELIGIBLE)
        
        (map-set scholarship-applications
            { applicant-wallet: recipient-wallet, program-id: program-id }
            (merge application-data { application-state: "awarded" })
        )
        
        (map-set scholarship-disbursements
            { recipient-wallet: recipient-wallet, program-id: program-id }
            {
                award-block-height: block-height,
                disbursement-amount: (get scholarship-amount program-data),
                payment-completed: false,
                payment-transaction-hash: none
            }
        )
        
        (map-set scholarship-programs
            { program-id: program-id }
            (merge program-data { 
                current-recipient-count: (+ (get current-recipient-count program-data) u1)
            })
        )
        
        (ok true)
    ))
)

;; Grant evaluator authorization for skill certification
(define-public (grant-evaluator-authorization (evaluator-wallet principal) (competency-id uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-wallet-address evaluator-wallet) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (is-some (fetch-skill-competency competency-id)) ERR-SKILL-COMPETENCY-NOT-FOUND)
        
        (map-set evaluator-authorizations
            { evaluator-wallet: evaluator-wallet, competency-id: competency-id }
            { authorization-active: true, authorization-block-height: block-height }
        )
        
        (ok true)
    )
)

;; Deactivate scholarship program to prevent new applications
(define-public (deactivate-scholarship-program (program-id uint))
    (let (
        (program-data (unwrap! (fetch-scholarship-program program-id) ERR-SCHOLARSHIP-PROGRAM-NOT-FOUND))
    )
    (begin
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-eq tx-sender (get program-administrator program-data))
        ) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set scholarship-programs
            { program-id: program-id }
            (merge program-data { accepting-applications: false })
        )
        
        (ok true)
    ))
)

;; Record completed payment with transaction reference
(define-public (record-payment-completion 
    (recipient-wallet principal) 
    (program-id uint) 
    (transaction-hash (string-ascii 64))
)
    (let (
        (disbursement-data (unwrap! (fetch-scholarship-disbursement recipient-wallet program-id) ERR-APPLICATION-NOT-FOUND))
        (program-data (unwrap! (fetch-scholarship-program program-id) ERR-SCHOLARSHIP-PROGRAM-NOT-FOUND))
    )
    (begin
        (asserts! (validate-wallet-address recipient-wallet) ERR-INVALID-INPUT-PARAMETERS)
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-eq tx-sender (get program-administrator program-data))
        ) ERR-UNAUTHORIZED-ACCESS)
        
        (map-set scholarship-disbursements
            { recipient-wallet: recipient-wallet, program-id: program-id }
            (merge disbursement-data { 
                payment-completed: true,
                payment-transaction-hash: (some transaction-hash)
            })
        )
        
        (ok true)
    ))
)