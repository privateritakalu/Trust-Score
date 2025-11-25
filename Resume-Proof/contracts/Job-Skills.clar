;; Skill Verification Credential System Smart Contract
;; A decentralized platform for issuing, managing, and verifying professional skill credentials as blockchain-based micro-credentials

;; Error codes for operation failures
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-CREDENTIAL-NOT-FOUND (err u101))
(define-constant ERR-CREDENTIAL-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-CREDENTIAL-DATA (err u103))
(define-constant ERR-CREDENTIAL-EXPIRED (err u104))
(define-constant ERR-ISSUER-NOT-AUTHORIZED (err u105))
(define-constant ERR-CREDENTIAL-REVOKED (err u106))
(define-constant ERR-INVALID-DURATION (err u107))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u108))
(define-constant ERR-ISSUER-ALREADY-REGISTERED (err u109))
(define-constant ERR-ISSUER-NOT-REGISTERED (err u110))
(define-constant ERR-INVALID-PRINCIPAL (err u111))
(define-constant ERR-INVALID-ID (err u112))

;; Administrative contract owner
(define-constant contract-administrator tx-sender)

;; Fee required for credential issuance in microSTX
(define-constant credential-issuance-fee u1000000)

;; Credential lifecycle status indicators
(define-constant status-valid u1)
(define-constant status-time-expired u2)
(define-constant status-manually-revoked u3)

;; Validation boundary constants
(define-constant maximum-credential-identifier u999999999)
(define-constant maximum-reputation-points u1000)

;; Core credential data structure storing all credential information
(define-map credential-records
  { credential-identifier: uint }
  {
    credential-holder: principal,
    credential-issuer: principal,
    skill-title: (string-ascii 100),
    skill-domain: (string-ascii 50),
    proficiency-level: uint,
    issuance-timestamp: uint,
    expiration-timestamp: uint,
    content-hash: (string-ascii 64),
    current-status: uint,
    total-verifications: uint
  }
)

;; Issuer authority registry tracking authorized credential providers
(define-map issuer-registry
  { issuer-address: principal }
  {
    organization-name: (string-ascii 100),
    enrollment-timestamp: uint,
    total-credentials-issued: uint,
    trust-score: uint,
    active-status: bool
  }
)

;; Ownership mapping linking users to their credentials
(define-map credential-ownership
  { holder-address: principal, credential-identifier: uint }
  { is-owner: bool }
)

;; Sequential counter for generating unique credential identifiers
(define-data-var next-credential-id uint u0)

;; Accumulated platform revenue tracker
(define-data-var accumulated-platform-fees uint u0)

;; Validates that the provided address is not the contract administrator
(define-private (validate-standard-principal (address principal))
  (not (is-eq address contract-administrator))
)

;; Ensures credential identifier falls within acceptable range
(define-private (validate-credential-identifier (identifier uint))
  (and (> identifier u0) (<= identifier maximum-credential-identifier))
)

;; Registers a new authorized issuer organization
(define-public (enroll-credential-issuer (organization-name (string-ascii 100)))
  (let
    (
      (issuer-principal tx-sender)
      (blockchain-timestamp (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    ;; Verify issuer is a valid principal
    (asserts! (validate-standard-principal issuer-principal) ERR-INVALID-PRINCIPAL)
    
    ;; Prevent duplicate issuer registration
    (asserts! (is-none (map-get? issuer-registry { issuer-address: issuer-principal })) ERR-ISSUER-ALREADY-REGISTERED)
    
    ;; Require non-empty organization name
    (asserts! (> (len organization-name) u0) ERR-INVALID-CREDENTIAL-DATA)
    
    ;; Store issuer registration with initial metrics
    (ok (map-set issuer-registry
      { issuer-address: issuer-principal }
      {
        organization-name: organization-name,
        enrollment-timestamp: blockchain-timestamp,
        total-credentials-issued: u0,
        trust-score: u100,
        active-status: true
      }
    ))
  )
)

;; Creates and issues a new skill credential to a recipient
(define-public (create-skill-credential 
  (recipient-address principal)
  (skill-title (string-ascii 100))
  (skill-domain (string-ascii 50))
  (proficiency-level uint)
  (validity-period-days uint)
  (content-hash (string-ascii 64))
)
  (let
    (
      (issuing-authority tx-sender)
      (new-credential-id (+ (var-get next-credential-id) u1))
      (current-timestamp (unwrap-panic (get-block-info? time (- block-height u1))))
      (calculated-expiry (+ current-timestamp (* validity-period-days u86400)))
      (issuer-profile (map-get? issuer-registry { issuer-address: issuing-authority }))
    )
    ;; Validate recipient is a standard principal
    (asserts! (is-standard recipient-address) ERR-INVALID-PRINCIPAL)
    
    ;; Ensure credential ID is within valid bounds
    (asserts! (validate-credential-identifier new-credential-id) ERR-INVALID-ID)
    
    ;; Confirm issuer is registered and active
    (asserts! (is-some issuer-profile) ERR-ISSUER-NOT-REGISTERED)
    (asserts! (get active-status (unwrap-panic issuer-profile)) ERR-ISSUER-NOT-AUTHORIZED)
    
    ;; Validate credential content parameters
    (asserts! (> (len skill-title) u0) ERR-INVALID-CREDENTIAL-DATA)
    (asserts! (> (len skill-domain) u0) ERR-INVALID-CREDENTIAL-DATA)
    (asserts! (and (>= proficiency-level u1) (<= proficiency-level u5)) ERR-INVALID-CREDENTIAL-DATA)
    (asserts! (and (>= validity-period-days u1) (<= validity-period-days u3650)) ERR-INVALID-DURATION)
    (asserts! (> (len content-hash) u0) ERR-INVALID-CREDENTIAL-DATA)
    
    ;; Verify sufficient funds for platform fee
    (asserts! (>= (stx-get-balance tx-sender) credential-issuance-fee) ERR-INSUFFICIENT-PAYMENT)
    
    ;; Process platform fee payment
    (try! (stx-transfer? credential-issuance-fee tx-sender contract-administrator))
    
    ;; Store new credential record
    (map-set credential-records
      { credential-identifier: new-credential-id }
      {
        credential-holder: recipient-address,
        credential-issuer: issuing-authority,
        skill-title: skill-title,
        skill-domain: skill-domain,
        proficiency-level: proficiency-level,
        issuance-timestamp: current-timestamp,
        expiration-timestamp: calculated-expiry,
        content-hash: content-hash,
        current-status: status-valid,
        total-verifications: u0
      }
    )
    
    ;; Establish ownership link
    (map-set credential-ownership
      { holder-address: recipient-address, credential-identifier: new-credential-id }
      { is-owner: true }
    )
    
    ;; Update issuer statistics
    (map-set issuer-registry
      { issuer-address: issuing-authority }
      (merge (unwrap-panic issuer-profile)
        { total-credentials-issued: (+ (get total-credentials-issued (unwrap-panic issuer-profile)) u1) }
      )
    )
    
    ;; Increment global tracking variables
    (var-set next-credential-id new-credential-id)
    (var-set accumulated-platform-fees (+ (var-get accumulated-platform-fees) credential-issuance-fee))
    
    (ok new-credential-id)
  )
)

;; Performs comprehensive credential verification with audit trail
(define-public (authenticate-credential (credential-identifier uint))
  (let
    (
      (verification-timestamp (unwrap-panic (get-block-info? time (- block-height u1))))
    )
    ;; Validate identifier is in acceptable range
    (asserts! (validate-credential-identifier credential-identifier) ERR-INVALID-ID)
    
    (let
      (
        (credential-info (map-get? credential-records { credential-identifier: credential-identifier }))
      )
      ;; Ensure credential exists in system
      (asserts! (is-some credential-info) ERR-CREDENTIAL-NOT-FOUND)
      
      (let
        (
          (credential-details (unwrap-panic credential-info))
        )
        ;; Verify credential has not been revoked
        (asserts! (is-eq (get current-status credential-details) status-valid) ERR-CREDENTIAL-REVOKED)
        
        ;; Confirm credential has not expired
        (asserts! (< verification-timestamp (get expiration-timestamp credential-details)) ERR-CREDENTIAL-EXPIRED)
        
        ;; Record verification event by incrementing counter
        (map-set credential-records
          { credential-identifier: credential-identifier }
          (merge credential-details
            { total-verifications: (+ (get total-verifications credential-details) u1) }
          )
        )
        
        ;; Return verification results with credential data
        (ok {
          is-valid: true,
          recipient: (get credential-holder credential-details),
          issuer: (get credential-issuer credential-details),
          skill-name: (get skill-title credential-details),
          competency-level: (get proficiency-level credential-details),
          issue-date: (get issuance-timestamp credential-details),
          expiry-date: (get expiration-timestamp credential-details)
        })
      )
    )
  )
)

;; Invalidates a credential (authorized personnel only)
(define-public (invalidate-credential (credential-identifier uint))
  (begin
    ;; Ensure identifier meets validation criteria
    (asserts! (validate-credential-identifier credential-identifier) ERR-INVALID-ID)
    
    (let
      (
        (credential-info (map-get? credential-records { credential-identifier: credential-identifier }))
      )
      ;; Verify credential exists
      (asserts! (is-some credential-info) ERR-CREDENTIAL-NOT-FOUND)
      
      (let
        (
          (credential-details (unwrap-panic credential-info))
        )
        ;; Restrict revocation to issuer or administrator
        (asserts! (or 
          (is-eq tx-sender (get credential-issuer credential-details))
          (is-eq tx-sender contract-administrator)
        ) ERR-UNAUTHORIZED-ACCESS)
        
        ;; Prevent revoking already revoked credentials
        (asserts! (is-eq (get current-status credential-details) status-valid) ERR-CREDENTIAL-REVOKED)
        
        ;; Update status to revoked
        (ok (map-set credential-records
          { credential-identifier: credential-identifier }
          (merge credential-details { current-status: status-manually-revoked })
        ))
      )
    )
  )
)

;; Retrieves complete credential information
(define-read-only (fetch-credential-data (credential-identifier uint))
  (if (validate-credential-identifier credential-identifier)
    (map-get? credential-records { credential-identifier: credential-identifier })
    none
  )
)

;; Verifies credential ownership for a specific user
(define-read-only (verify-credential-ownership (user-address principal) (credential-identifier uint))
  (if (and (is-standard user-address) (validate-credential-identifier credential-identifier))
    (default-to false 
      (get is-owner (map-get? credential-ownership { holder-address: user-address, credential-identifier: credential-identifier }))
    )
    false
  )
)

;; Retrieves issuer profile and performance metrics
(define-read-only (fetch-issuer-profile (issuer-address principal))
  (if (is-standard issuer-address)
    (map-get? issuer-registry { issuer-address: issuer-address })
    none
  )
)

;; Returns total number of credentials issued on platform
(define-read-only (get-total-credentials-issued)
  (var-get next-credential-id)
)

;; Returns cumulative platform revenue from fees
(define-read-only (get-total-platform-revenue)
  (var-get accumulated-platform-fees)
)

;; Checks credential validity status without recording verification
(define-read-only (query-credential-validity (credential-identifier uint))
  (if (validate-credential-identifier credential-identifier)
    (let
      (
        (credential-info (map-get? credential-records { credential-identifier: credential-identifier }))
        (current-timestamp (unwrap-panic (get-block-info? time (- block-height u1))))
      )
      (match credential-info
        credential-details
        (and
          (is-eq (get current-status credential-details) status-valid)
          (< current-timestamp (get expiration-timestamp credential-details))
        )
        false
      )
    )
    false
  )
)

;; Suspends an issuer's authorization (administrator only)
(define-public (suspend-issuer-authority (issuer-address principal))
  (begin
    ;; Restrict to administrator access
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate issuer principal format
    (asserts! (is-standard issuer-address) ERR-INVALID-PRINCIPAL)
    
    (let
      (
        (issuer-profile (map-get? issuer-registry { issuer-address: issuer-address }))
      )
      ;; Confirm issuer is registered
      (asserts! (is-some issuer-profile) ERR-ISSUER-NOT-REGISTERED)
      
      ;; Mark issuer as inactive
      (ok (map-set issuer-registry
        { issuer-address: issuer-address }
        (merge (unwrap-panic issuer-profile) { active-status: false })
      ))
    )
  )
)

;; Modifies issuer trust score (administrator only)
(define-public (adjust-issuer-trust-score (issuer-address principal) (updated-score uint))
  (begin
    ;; Verify administrator authorization
    (asserts! (is-eq tx-sender contract-administrator) ERR-UNAUTHORIZED-ACCESS)
    
    ;; Validate issuer principal format
    (asserts! (is-standard issuer-address) ERR-INVALID-PRINCIPAL)
    
    ;; Ensure score within valid range
    (asserts! (<= updated-score maximum-reputation-points) ERR-INVALID-CREDENTIAL-DATA)
    
    (let
      (
        (issuer-profile (map-get? issuer-registry { issuer-address: issuer-address }))
      )
      ;; Confirm issuer exists in registry
      (asserts! (is-some issuer-profile) ERR-ISSUER-NOT-REGISTERED)
      
      ;; Apply new trust score
      (ok (map-set issuer-registry
        { issuer-address: issuer-address }
        (merge (unwrap-panic issuer-profile) { trust-score: updated-score })
      ))
    )
  )
)