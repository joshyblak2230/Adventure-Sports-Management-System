;; Adventure Sports Insurance and Liability Management Contract
;; Manages insurance policies, liability tracking, incident reports, and claims processing

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-POLICY-NOT-FOUND (err u301))
(define-constant ERR-INVALID-INPUT (err u302))
(define-constant ERR-POLICY-EXPIRED (err u303))
(define-constant ERR-CLAIM-NOT-FOUND (err u304))
(define-constant ERR-INCIDENT-NOT-FOUND (err u305))
(define-constant ERR-INSUFFICIENT-COVERAGE (err u306))
(define-constant ERR-CLAIM-ALREADY-PROCESSED (err u307))

;; Data Variables
(define-data-var contract-active bool true)
(define-data-var next-policy-id uint u1)
(define-data-var next-claim-id uint u1)
(define-data-var next-incident-id uint u1)

;; Policy status constants
(define-constant POLICY-ACTIVE "active")
(define-constant POLICY-EXPIRED "expired")
(define-constant POLICY-SUSPENDED "suspended")
(define-constant POLICY-CANCELLED "cancelled")

;; Claim status constants
(define-constant CLAIM-PENDING "pending")
(define-constant CLAIM-APPROVED "approved")
(define-constant CLAIM-DENIED "denied")
(define-constant CLAIM-PAID "paid")

;; Incident severity levels
(define-constant SEVERITY-MINOR u1)
(define-constant SEVERITY-MODERATE u2)
(define-constant SEVERITY-MAJOR u3)
(define-constant SEVERITY-CRITICAL u4)

;; Data Maps
(define-map insurance-policies
  { policy-id: uint }
  {
    policy-holder: principal,
    insurance-provider: (string-ascii 100),
    policy-number: (string-ascii 50),
    policy-type: (string-ascii 50),
    coverage-amount: uint,
    deductible: uint,
    premium: uint,
    effective-date: uint,
    expiry-date: uint,
    status: (string-ascii 20),
    covered-activities: (list 20 (string-ascii 50))
  }
)

(define-map liability-waivers
  { waiver-id: uint }
  {
    participant-id: principal,
    activity-type: (string-ascii 50),
    waiver-type: (string-ascii 50),
    liability-limit: uint,
    effective-date: uint,
    expiry-date: uint,
    witness: principal,
    legal-document-hash: (string-ascii 64),
    active: bool
  }
)

(define-map incident-reports
  { incident-id: uint }
  {
    reporter: principal,
    participant-id: principal,
    activity-type: (string-ascii 50),
    incident-date: uint,
    incident-time: uint,
    location: (string-ascii 200),
    severity-level: uint,
    description: (string-ascii 500),
    injuries: (string-ascii 300),
    witnesses: (list 5 principal),
    equipment-involved: (list 10 uint),
    weather-conditions: (string-ascii 200),
    guide-id: principal,
    emergency-response: bool,
    medical-attention: bool
  }
)

(define-map insurance-claims
  { claim-id: uint }
  {
    claimant: principal,
    policy-id: uint,
    incident-id: uint,
    claim-amount: uint,
    claim-type: (string-ascii 50),
    filing-date: uint,
    status: (string-ascii 20),
    adjuster: principal,
    settlement-amount: uint,
    settlement-date: uint,
    notes: (string-ascii 500)
  }
)

(define-map coverage-verification
  { participant-id: principal, activity-type: (string-ascii 50) }
  {
    policy-id: uint,
    coverage-confirmed: bool,
    coverage-amount: uint,
    verification-date: uint,
    verifier: principal
  }
)

(define-map authorized-adjusters
  { adjuster-id: principal }
  {
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    insurance-company: (string-ascii 100),
    active: bool
  }
)

;; Read-only functions

(define-read-only (get-policy-details (policy-id uint))
  (map-get? insurance-policies { policy-id: policy-id })
)

(define-read-only (get-incident-report (incident-id uint))
  (map-get? incident-reports { incident-id: incident-id })
)

(define-read-only (get-claim-details (claim-id uint))
  (map-get? insurance-claims { claim-id: claim-id })
)

(define-read-only (is-activity-covered (participant-id principal) (activity-type (string-ascii 50)))
  (match (map-get? coverage-verification { participant-id: participant-id, activity-type: activity-type })
    coverage-data
    (let (
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
      (verification-date (get verification-date coverage-data))
      (coverage-confirmed (get coverage-confirmed coverage-data))
    )
    (ok (and
      coverage-confirmed
      (< (- current-time verification-date) u2592000) ;; Verification valid for 30 days
    )))
    (err ERR-POLICY-NOT-FOUND)
  )
)

(define-read-only (get-policy-status (policy-id uint))
  (match (map-get? insurance-policies { policy-id: policy-id })
    policy-data
    (let (
      (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
      (expiry-date (get expiry-date policy-data))
      (status (get status policy-data))
    )
    (ok (if (and (is-eq status POLICY-ACTIVE) (> expiry-date current-time))
      POLICY-ACTIVE
      POLICY-EXPIRED
    )))
    (err ERR-POLICY-NOT-FOUND)
  )
)

(define-read-only (get-coverage-amount (policy-id uint))
  (match (map-get? insurance-policies { policy-id: policy-id })
    policy-data (ok (get coverage-amount policy-data))
    (err ERR-POLICY-NOT-FOUND)
  )
)

;; Public functions

(define-public (register-insurance-policy
  (insurance-provider (string-ascii 100))
  (policy-number (string-ascii 50))
  (policy-type (string-ascii 50))
  (coverage-amount uint)
  (deductible uint)
  (premium uint)
  (expiry-date uint)
  (covered-activities (list 20 (string-ascii 50))))
  (let (
    (policy-id (var-get next-policy-id))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
  (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
  (asserts! (> (len insurance-provider) u0) ERR-INVALID-INPUT)
  (asserts! (> (len policy-number) u0) ERR-INVALID-INPUT)
  (asserts! (> coverage-amount u0) ERR-INVALID-INPUT)
  (asserts! (> expiry-date current-time) ERR-INVALID-INPUT)

  (map-set insurance-policies
    { policy-id: policy-id }
    {
      policy-holder: tx-sender,
      insurance-provider: insurance-provider,
      policy-number: policy-number,
      policy-type: policy-type,
      coverage-amount: coverage-amount,
      deductible: deductible,
      premium: premium,
      effective-date: current-time,
      expiry-date: expiry-date,
      status: POLICY-ACTIVE,
      covered-activities: covered-activities
    }
  )

  (var-set next-policy-id (+ policy-id u1))
  (ok policy-id)
  )
)

(define-public (file-incident-report
  (participant-id principal)
  (activity-type (string-ascii 50))
  (location (string-ascii 200))
  (severity-level uint)
  (description (string-ascii 500))
  (injuries (string-ascii 300))
  (witnesses (list 5 principal))
  (equipment-involved (list 10 uint))
  (weather-conditions (string-ascii 200))
  (emergency-response bool)
  (medical-attention bool))
  (let (
    (incident-id (var-get next-incident-id))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
  (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
  (asserts! (> (len activity-type) u0) ERR-INVALID-INPUT)
  (asserts! (> (len description) u0) ERR-INVALID-INPUT)
  (asserts! (and (>= severity-level u1) (<= severity-level u4)) ERR-INVALID-INPUT)

  (map-set incident-reports
    { incident-id: incident-id }
    {
      reporter: tx-sender,
      participant-id: participant-id,
      activity-type: activity-type,
      incident-date: current-time,
      incident-time: current-time,
      location: location,
      severity-level: severity-level,
      description: description,
      injuries: injuries,
      witnesses: witnesses,
      equipment-involved: equipment-involved,
      weather-conditions: weather-conditions,
      guide-id: tx-sender,
      emergency-response: emergency-response,
      medical-attention: medical-attention
    }
  )

  (var-set next-incident-id (+ incident-id u1))
  (ok incident-id)
  )
)

(define-public (file-insurance-claim
  (policy-id uint)
  (incident-id uint)
  (claim-amount uint)
  (claim-type (string-ascii 50)))
  (let (
    (claim-id (var-get next-claim-id))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    (policy-data (unwrap! (map-get? insurance-policies { policy-id: policy-id }) ERR-POLICY-NOT-FOUND))
    (incident-data (unwrap! (map-get? incident-reports { incident-id: incident-id }) ERR-INCIDENT-NOT-FOUND))
  )
  (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
  (asserts! (is-eq tx-sender (get policy-holder policy-data)) ERR-NOT-AUTHORIZED)
  (asserts! (> claim-amount u0) ERR-INVALID-INPUT)
  (asserts! (<= claim-amount (get coverage-amount policy-data)) ERR-INSUFFICIENT-COVERAGE)
  (asserts! (> (len claim-type) u0) ERR-INVALID-INPUT)

  (map-set insurance-claims
    { claim-id: claim-id }
    {
      claimant: tx-sender,
      policy-id: policy-id,
      incident-id: incident-id,
      claim-amount: claim-amount,
      claim-type: claim-type,
      filing-date: current-time,
      status: CLAIM-PENDING,
      adjuster: CONTRACT-OWNER,
      settlement-amount: u0,
      settlement-date: u0,
      notes: ""
    }
  )

  (var-set next-claim-id (+ claim-id u1))
  (ok claim-id)
  )
)

(define-public (process-claim
  (claim-id uint)
  (new-status (string-ascii 20))
  (settlement-amount uint)
  (notes (string-ascii 500)))
  (let (
    (claim-data (unwrap! (map-get? insurance-claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    (adjuster-data (unwrap! (map-get? authorized-adjusters { adjuster-id: tx-sender }) ERR-NOT-AUTHORIZED))
  )
  (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
  (asserts! (get active adjuster-data) ERR-NOT-AUTHORIZED)
  (asserts! (is-eq (get status claim-data) CLAIM-PENDING) ERR-CLAIM-ALREADY-PROCESSED)
  (asserts! (or
    (is-eq new-status CLAIM-APPROVED)
    (is-eq new-status CLAIM-DENIED)
    (is-eq new-status CLAIM-PAID)
  ) ERR-INVALID-INPUT)

  (map-set insurance-claims
    { claim-id: claim-id }
    (merge claim-data {
      status: new-status,
      adjuster: tx-sender,
      settlement-amount: settlement-amount,
      settlement-date: current-time,
      notes: notes
    })
  )
  (ok true)
  )
)

(define-public (verify-coverage
  (participant-id principal)
  (activity-type (string-ascii 50))
  (policy-id uint))
  (let (
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
    (policy-data (unwrap! (map-get? insurance-policies { policy-id: policy-id }) ERR-POLICY-NOT-FOUND))
  )
  (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
  (asserts! (is-eq (get status policy-data) POLICY-ACTIVE) ERR-POLICY-EXPIRED)
  (asserts! (> (get expiry-date policy-data) current-time) ERR-POLICY-EXPIRED)

  (map-set coverage-verification
    { participant-id: participant-id, activity-type: activity-type }
    {
      policy-id: policy-id,
      coverage-confirmed: true,
      coverage-amount: (get coverage-amount policy-data),
      verification-date: current-time,
      verifier: tx-sender
    }
  )
  (ok true)
  )
)

(define-public (update-policy-status (policy-id uint) (new-status (string-ascii 20)))
  (let (
    (policy-data (unwrap! (map-get? insurance-policies { policy-id: policy-id }) ERR-POLICY-NOT-FOUND))
  )
  (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
  (asserts! (or (is-eq tx-sender (get policy-holder policy-data)) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
  (asserts! (or
    (is-eq new-status POLICY-ACTIVE)
    (is-eq new-status POLICY-SUSPENDED)
    (is-eq new-status POLICY-CANCELLED)
  ) ERR-INVALID-INPUT)

  (map-set insurance-policies
    { policy-id: policy-id }
    (merge policy-data { status: new-status })
  )
  (ok true)
  )
)

;; Admin functions
(define-public (register-adjuster
  (adjuster-id principal)
  (name (string-ascii 100))
  (license-number (string-ascii 50))
  (insurance-company (string-ascii 100)))
  (begin
  (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
  (asserts! (> (len name) u0) ERR-INVALID-INPUT)
  (asserts! (> (len license-number) u0) ERR-INVALID-INPUT)

  (map-set authorized-adjusters
    { adjuster-id: adjuster-id }
    {
      name: name,
      license-number: license-number,
      insurance-company: insurance-company,
      active: true
    }
  )
  (ok true)
  )
)

(define-public (toggle-contract-status)
  (begin
  (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
  (var-set contract-active (not (var-get contract-active)))
  (ok (var-get contract-active))
  )
)

(define-public (emergency-claim-override (claim-id uint) (override-amount uint))
  (let (
    (claim-data (unwrap! (map-get? insurance-claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
    (current-time (unwrap-panic (get-block-info? time (- block-height u1))))
  )
  (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
  (asserts! (> override-amount u0) ERR-INVALID-INPUT)

  (map-set insurance-claims
    { claim-id: claim-id }
    (merge claim-data {
      status: CLAIM-APPROVED,
      settlement-amount: override-amount,
      settlement-date: current-time,
      notes: "Emergency override by contract owner"
    })
  )
  (ok true)
  )
)
