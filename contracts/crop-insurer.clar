;; title: crop-insurer
;; version: 1.0.0
;; summary: Provides parametric crop insurance based on weather data and satellite imagery
;; description: Manages insurance pool contributions, processes automatic claims payouts,
;;              and facilitates risk sharing among farmers.

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u200))
(define-constant ERR-INVALID-POLICY (err u201))
(define-constant ERR-INSUFFICIENT-PREMIUM (err u202))
(define-constant ERR-POLICY-NOT-FOUND (err u203))
(define-constant ERR-POLICY-EXPIRED (err u204))
(define-constant ERR-CLAIM-ALREADY-PAID (err u205))
(define-constant ERR-INVALID-WEATHER-DATA (err u206))
(define-constant ERR-POOL-INSUFFICIENT (err u207))
(define-constant ERR-ORACLE-ERROR (err u208))
(define-constant ERR-INVALID-RISK-LEVEL (err u209))
(define-constant ERR-COVERAGE-EXCEEDED (err u210))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-PREMIUM-AMOUNT u100000) ;; 0.1 STX minimum premium
(define-constant MAX-COVERAGE-AMOUNT u100000000) ;; 100 STX maximum coverage
(define-constant POLICY-DURATION u8760) ;; 1 year in hours
(define-constant CLAIM-WINDOW u720) ;; 30 days to file claim
(define-constant ORACLE-THRESHOLD u3) ;; Minimum oracle confirmations

;; Data variables
(define-data-var policy-counter uint u0)
(define-data-var total-pool-balance uint u0)
(define-data-var total-claims-paid uint u0)
(define-data-var oracle-fee-rate uint u100) ;; 1% oracle fee in basis points
(define-data-var risk-multiplier uint u150) ;; 1.5x risk adjustment factor
(define-data-var emergency-pause bool false)

;; Insurance policies
(define-map insurance-policies
  { policy-id: uint }
  {
    farmer: principal,
    crop-type: (string-ascii 64),
    farm-location: { latitude: int, longitude: int },
    coverage-amount: uint,
    premium-paid: uint,
    policy-start: uint,
    policy-end: uint,
    risk-parameters: {
      min-rainfall: uint,
      max-rainfall: uint,
      min-temperature: int,
      max-temperature: int,
      drought-threshold: uint,
      flood-threshold: uint
    },
    status: (string-ascii 20),
    claim-count: uint
  }
)

;; Pool contributors and their shares
(define-map pool-contributors
  { contributor: principal }
  {
    total-contributed: uint,
    current-balance: uint,
    share-percentage: uint,
    join-date: uint,
    total-returns: uint,
    risk-tolerance: uint
  }
)

;; Weather data submissions from oracles
(define-map weather-reports
  { report-id: uint }
  {
    oracle: principal,
    location: { latitude: int, longitude: int },
    timestamp: uint,
    temperature: int,
    rainfall: uint,
    humidity: uint,
    wind-speed: uint,
    verified: bool,
    confidence-score: uint
  }
)

;; Insurance claims tracking
(define-map insurance-claims
  { claim-id: uint }
  {
    policy-id: uint,
    claimant: principal,
    claim-type: (string-ascii 64),
    claimed-loss: uint,
    filed-date: uint,
    weather-evidence: (list 10 uint),
    satellite-evidence: (optional (string-ascii 256)),
    status: (string-ascii 20),
    payout-amount: uint,
    processed-date: uint
  }
)

;; Oracle validation and reputation
(define-map oracle-registry
  { oracle: principal }
  {
    reputation-score: uint,
    total-reports: uint,
    accurate-reports: uint,
    stake-amount: uint,
    last-report-date: uint,
    active: bool
  }
)

;; Risk assessment cache
(define-map risk-assessments
  { location: { latitude: int, longitude: int }, crop-type: (string-ascii 64) }
  {
    base-risk-score: uint,
    historical-loss-rate: uint,
    climate-risk-factor: uint,
    last-updated: uint,
    assessment-confidence: uint
  }
)

;; Claim validation results
(define-map claim-validations
  { claim-id: uint }
  {
    oracle-votes: (list 10 { oracle: principal, valid: bool, confidence: uint }),
    consensus-reached: bool,
    validation-score: uint,
    final-decision: bool,
    validated-date: uint
  }
)

;; Public functions

;; Purchase crop insurance policy
(define-public (purchase-insurance
  (crop-type (string-ascii 64))
  (farm-lat int)
  (farm-lon int)
  (coverage-amount uint)
  (min-rainfall uint)
  (max-rainfall uint)
  (min-temp int)
  (max-temp int)
  (drought-threshold uint)
  (flood-threshold uint))
  (let (
    (policy-id (+ (var-get policy-counter) u1))
    (risk-score (unwrap! (calculate-risk-premium crop-type farm-lat farm-lon coverage-amount) ERR-INVALID-RISK-LEVEL))
    (premium-required (get premium risk-score))
  )
    (asserts! (not (var-get emergency-pause)) ERR-UNAUTHORIZED)
    (asserts! (>= coverage-amount MIN-PREMIUM-AMOUNT) ERR-INVALID-POLICY)
    (asserts! (<= coverage-amount MAX-COVERAGE-AMOUNT) ERR-INVALID-POLICY)
    (asserts! (>= premium-required MIN-PREMIUM-AMOUNT) ERR-INSUFFICIENT-PREMIUM)
    
    ;; Transfer premium to insurance pool
    (try! (stx-transfer? premium-required tx-sender (as-contract tx-sender)))
    
    ;; Create insurance policy
    (map-set insurance-policies { policy-id: policy-id }
      {
        farmer: tx-sender,
        crop-type: crop-type,
        farm-location: { latitude: farm-lat, longitude: farm-lon },
        coverage-amount: coverage-amount,
        premium-paid: premium-required,
        policy-start: block-height,
        policy-end: (+ block-height POLICY-DURATION),
        risk-parameters: {
          min-rainfall: min-rainfall,
          max-rainfall: max-rainfall,
          min-temperature: min-temp,
          max-temperature: max-temp,
          drought-threshold: drought-threshold,
          flood-threshold: flood-threshold
        },
        status: "active",
        claim-count: u0
      }
    )
    
    ;; Update contract state
    (var-set policy-counter policy-id)
    (var-set total-pool-balance (+ (var-get total-pool-balance) premium-required))
    
    (ok policy-id)
  )
)

;; File insurance claim
(define-public (file-claim
  (policy-id uint)
  (claim-type (string-ascii 64))
  (claimed-loss uint)
  (weather-report-ids (list 10 uint))
  (satellite-evidence (optional (string-ascii 256))))
  (let (
    (policy-data (unwrap! (map-get? insurance-policies { policy-id: policy-id }) ERR-POLICY-NOT-FOUND))
    (claim-id (+ (var-get policy-counter) u1000))
  )
    (asserts! (is-eq tx-sender (get farmer policy-data)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status policy-data) "active") ERR-INVALID-POLICY)
    (asserts! (<= block-height (get policy-end policy-data)) ERR-POLICY-EXPIRED)
    (asserts! (> claimed-loss u0) ERR-INVALID-POLICY)
    (asserts! (<= claimed-loss (get coverage-amount policy-data)) ERR-COVERAGE-EXCEEDED)
    
    ;; Create claim record
    (map-set insurance-claims { claim-id: claim-id }
      {
        policy-id: policy-id,
        claimant: tx-sender,
        claim-type: claim-type,
        claimed-loss: claimed-loss,
        filed-date: block-height,
        weather-evidence: weather-report-ids,
        satellite-evidence: satellite-evidence,
        status: "pending",
        payout-amount: u0,
        processed-date: u0
      }
    )
    
    ;; Update policy claim count
    (map-set insurance-policies { policy-id: policy-id }
      (merge policy-data { claim-count: (+ (get claim-count policy-data) u1) })
    )
    
    (ok claim-id)
  )
)

;; Oracle submits weather data
(define-public (submit-weather-data
  (location-lat int)
  (location-lon int)
  (temperature int)
  (rainfall uint)
  (humidity uint)
  (wind-speed uint)
  (confidence-score uint))
  (let (
    (report-id (+ (var-get policy-counter) u2000))
    (oracle-data (default-to
      {
        reputation-score: u50,
        total-reports: u0,
        accurate-reports: u0,
        stake-amount: u0,
        last-report-date: u0,
        active: true
      }
      (map-get? oracle-registry { oracle: tx-sender })
    ))
  )
    (asserts! (get active oracle-data) ERR-UNAUTHORIZED)
    (asserts! (<= confidence-score u100) ERR-INVALID-WEATHER-DATA)
    
    ;; Record weather report
    (map-set weather-reports { report-id: report-id }
      {
        oracle: tx-sender,
        location: { latitude: location-lat, longitude: location-lon },
        timestamp: block-height,
        temperature: temperature,
        rainfall: rainfall,
        humidity: humidity,
        wind-speed: wind-speed,
        verified: false,
        confidence-score: confidence-score
      }
    )
    
    ;; Update oracle statistics
    (map-set oracle-registry { oracle: tx-sender }
      (merge oracle-data {
        total-reports: (+ (get total-reports oracle-data) u1),
        last-report-date: block-height
      })
    )
    
    (ok report-id)
  )
)

;; Process claim payout based on oracle consensus
(define-public (process-claim-payout (claim-id uint))
  (let (
    (claim-data (unwrap! (map-get? insurance-claims { claim-id: claim-id }) ERR-POLICY-NOT-FOUND))
    (policy-data (unwrap! (map-get? insurance-policies { policy-id: (get policy-id claim-data) }) ERR-POLICY-NOT-FOUND))
    (validation-result (unwrap! (map-get? claim-validations { claim-id: claim-id }) ERR-ORACLE-ERROR))
  )
    (asserts! (is-eq (get status claim-data) "pending") ERR-CLAIM-ALREADY-PAID)
    (asserts! (get consensus-reached validation-result) ERR-ORACLE-ERROR)
    (asserts! (get final-decision validation-result) ERR-ORACLE-ERROR)
    
    (if (get final-decision validation-result)
      (let (
        (payout-amount (if (<= (get claimed-loss claim-data) (get coverage-amount policy-data))
                         (get claimed-loss claim-data)
                         (get coverage-amount policy-data)))
        (oracle-fee (/ (* payout-amount (var-get oracle-fee-rate)) u10000))
        (net-payout (- payout-amount oracle-fee))
      )
        (asserts! (<= payout-amount (var-get total-pool-balance)) ERR-POOL-INSUFFICIENT)
        
        ;; Transfer payout to farmer
        (try! (as-contract (stx-transfer? net-payout tx-sender (get claimant claim-data))))
        
        ;; Update claim status
        (map-set insurance-claims { claim-id: claim-id }
          (merge claim-data {
            status: "paid",
            payout-amount: net-payout,
            processed-date: block-height
          })
        )
        
        ;; Update pool balance
        (var-set total-pool-balance (- (var-get total-pool-balance) payout-amount))
        (var-set total-claims-paid (+ (var-get total-claims-paid) net-payout))
        
        (ok net-payout)
      )
      ;; Claim rejected
      (begin
        (map-set insurance-claims { claim-id: claim-id }
          (merge claim-data {
            status: "rejected",
            processed-date: block-height
          })
        )
        (ok u0)
      )
    )
  )
)

;; Contribute to insurance pool
(define-public (contribute-to-pool (amount uint) (risk-tolerance uint))
  (let (
    (current-contribution (default-to
      {
        total-contributed: u0,
        current-balance: u0,
        share-percentage: u0,
        join-date: block-height,
        total-returns: u0,
        risk-tolerance: risk-tolerance
      }
      (map-get? pool-contributors { contributor: tx-sender })
    ))
  )
    (asserts! (> amount u0) ERR-INSUFFICIENT-PREMIUM)
    (asserts! (<= risk-tolerance u100) ERR-INVALID-RISK-LEVEL)
    
    ;; Transfer contribution to pool
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update contributor record
    (map-set pool-contributors { contributor: tx-sender }
      (merge current-contribution {
        total-contributed: (+ (get total-contributed current-contribution) amount),
        current-balance: (+ (get current-balance current-contribution) amount)
      })
    )
    
    ;; Update total pool balance
    (var-set total-pool-balance (+ (var-get total-pool-balance) amount))
    
    (ok true)
  )
)

;; Read-only functions

;; Get policy details
(define-read-only (get-policy-details (policy-id uint))
  (map-get? insurance-policies { policy-id: policy-id })
)

;; Get claim details
(define-read-only (get-claim-details (claim-id uint))
  (map-get? insurance-claims { claim-id: claim-id })
)

;; Get weather report
(define-read-only (get-weather-report (report-id uint))
  (map-get? weather-reports { report-id: report-id })
)

;; Get pool contributor info
(define-read-only (get-contributor-info (contributor principal))
  (map-get? pool-contributors { contributor: contributor })
)

;; Get oracle information
(define-read-only (get-oracle-info (oracle principal))
  (map-get? oracle-registry { oracle: oracle })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-policies: (var-get policy-counter),
    total-pool-balance: (var-get total-pool-balance),
    total-claims-paid: (var-get total-claims-paid),
    oracle-fee-rate: (var-get oracle-fee-rate),
    emergency-pause: (var-get emergency-pause)
  }
)

;; Calculate risk-based premium
(define-read-only (calculate-risk-premium
  (crop-type (string-ascii 64))
  (latitude int)
  (longitude int)
  (coverage-amount uint))
  (let (
    (base-rate u250) ;; 2.5% base rate
    (location-risk (get-location-risk-factor latitude longitude))
    (crop-risk (get-crop-risk-factor crop-type))
    (coverage-risk (/ coverage-amount u1000000)) ;; Risk increases with coverage
    (total-risk-score (+ (+ location-risk crop-risk) coverage-risk))
    (premium-amount (/ (* coverage-amount (* base-rate total-risk-score)) u100000))
  )
    (some {
      premium: premium-amount,
      risk-score: total-risk-score,
      base-rate: base-rate
    })
  )
)

;; Private functions

;; Get location-based risk factor
(define-private (get-location-risk-factor (latitude int) (longitude int))
  ;; Simplified risk calculation based on geographic location
  (let (
    (abs-lat (if (> latitude 0) latitude (* latitude -1)))
    (tropical-risk (if (< abs-lat 2300) u150 u100)) ;; Higher risk in tropics (23 degrees)
    (coastal-risk (if (or (> longitude 18000) (< longitude -18000)) u120 u100)) ;; Simplified coastal risk
  )
    (/ (+ tropical-risk coastal-risk) u2)
  )
)

;; Get crop-specific risk factor
(define-private (get-crop-risk-factor (crop-type (string-ascii 64)))
  (if (or (is-eq crop-type "rice") (is-eq crop-type "corn"))
    u130 ;; Higher risk crops
    (if (or (is-eq crop-type "wheat") (is-eq crop-type "soybeans"))
      u110 ;; Medium risk crops
      u100 ;; Lower risk crops
    )
  )
)

;; Validate weather data consistency
(define-private (validate-weather-consistency
  (reports (list 10 uint))
  (claim-type (string-ascii 64)))
  (let (
    (valid-reports (filter-valid-reports reports))
    (consensus-threshold u70) ;; 70% consensus required
  )
    (> (len valid-reports) (/ (* (len reports) consensus-threshold) u100))
  )
)

;; Filter valid weather reports
(define-private (filter-valid-reports (report-ids (list 10 uint)))
  (filter is-report-valid report-ids)
)

;; Check if individual report is valid
(define-private (is-report-valid (report-id uint))
  (match (map-get? weather-reports { report-id: report-id })
    report-data (and (get verified report-data) (> (get confidence-score report-data) u70))
    false
  )
)

