;; title: harvest-tokenizer
;; version: 1.0.0
;; summary: Tokenizes future crop yields for pre-season funding and consumer contracts
;; description: Manages farmer-consumer contracts, tracks farming practices and certifications,
;;              and handles automated harvest delivery settlements.

;; Error constants
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-INVALID-HARVEST (err u101))
(define-constant ERR-INSUFFICIENT-FUNDS (err u102))
(define-constant ERR-HARVEST-NOT-FOUND (err u103))
(define-constant ERR-HARVEST-ALREADY-EXISTS (err u104))
(define-constant ERR-HARVEST-EXPIRED (err u105))
(define-constant ERR-INVALID-CERTIFICATION (err u106))
(define-constant ERR-SETTLEMENT-FAILED (err u107))
(define-constant ERR-CONSUMER-NOT-FOUND (err u108))
(define-constant ERR-INVALID-QUANTITY (err u109))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-HARVEST-VALUE u1000000) ;; 1 STX minimum
(define-constant MAX-HARVEST-DURATION u8760) ;; Maximum hours for harvest period
(define-constant CERTIFICATION-VALIDITY u4380) ;; Hours certification remains valid

;; Data variables
(define-data-var harvest-counter uint u0)
(define-data-var total-tokenized-value uint u0)
(define-data-var platform-fee-rate uint u250) ;; 2.5% in basis points
(define-data-var emergency-shutdown bool false)

;; Data maps for harvest tokenization
(define-map harvests
  { harvest-id: uint }
  {
    farmer: principal,
    crop-type: (string-ascii 64),
    estimated-quantity: uint,
    estimated-value: uint,
    funding-goal: uint,
    current-funding: uint,
    harvest-date: uint,
    delivery-deadline: uint,
    organic-certified: bool,
    sustainability-score: uint,
    status: (string-ascii 20),
    created-at: uint
  }
)

;; Consumer purchase tracking
(define-map consumer-purchases
  { harvest-id: uint, consumer: principal }
  {
    quantity-reserved: uint,
    amount-paid: uint,
    delivery-address: (string-ascii 256),
    special-requirements: (string-ascii 128),
    purchase-date: uint,
    delivery-status: (string-ascii 20)
  }
)

;; Farmer certifications and practices
(define-map farmer-profiles
  { farmer: principal }
  {
    farm-name: (string-ascii 128),
    location: (string-ascii 128),
    organic-certification: (optional uint),
    sustainability-certifications: (list 10 (string-ascii 64)),
    total-harvests-completed: uint,
    reputation-score: uint,
    last-audit-date: uint
  }
)

;; Funding contributors for each harvest
(define-map funding-contributors
  { harvest-id: uint, contributor: principal }
  {
    amount-contributed: uint,
    tokens-received: uint,
    contribution-date: uint,
    expected-return-rate: uint
  }
)

;; Settlement records
(define-map harvest-settlements
  { harvest-id: uint }
  {
    actual-quantity: uint,
    actual-quality-grade: uint,
    settlement-date: uint,
    total-distributed: uint,
    platform-fees-collected: uint,
    farmer-payment: uint,
    consumer-refunds: uint
  }
)

;; Public functions

;; Register a new harvest for tokenization
(define-public (create-harvest-token
  (crop-type (string-ascii 64))
  (estimated-quantity uint)
  (estimated-value uint)
  (funding-goal uint)
  (harvest-date uint)
  (delivery-deadline uint)
  (organic-certified bool)
  (sustainability-score uint))
  (begin
    (asserts! (not (var-get emergency-shutdown)) ERR-UNAUTHORIZED)
    (asserts! (>= estimated-value MIN-HARVEST-VALUE) ERR-INVALID-HARVEST)
    (asserts! (> harvest-date block-height) ERR-INVALID-HARVEST)
    (asserts! (> delivery-deadline harvest-date) ERR-INVALID-HARVEST)
    (asserts! (<= sustainability-score u100) ERR-INVALID-HARVEST)
    
    (let ((harvest-id (+ (var-get harvest-counter) u1)))
      (map-set harvests { harvest-id: harvest-id }
        {
          farmer: tx-sender,
          crop-type: crop-type,
          estimated-quantity: estimated-quantity,
          estimated-value: estimated-value,
          funding-goal: funding-goal,
          current-funding: u0,
          harvest-date: harvest-date,
          delivery-deadline: delivery-deadline,
          organic-certified: organic-certified,
          sustainability-score: sustainability-score,
          status: "funding",
          created-at: block-height
        }
      )
      (var-set harvest-counter harvest-id)
      (ok harvest-id)
    )
  )
)

;; Consumer reserves produce and provides funding
(define-public (reserve-produce
  (harvest-id uint)
  (quantity-reserved uint)
  (delivery-address (string-ascii 256))
  (special-requirements (string-ascii 128))
  (payment-amount uint))
  (let (
    (harvest-data (unwrap! (map-get? harvests { harvest-id: harvest-id }) ERR-HARVEST-NOT-FOUND))
    (current-funding (get current-funding harvest-data))
  )
    (asserts! (not (var-get emergency-shutdown)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status harvest-data) "funding") ERR-INVALID-HARVEST)
    (asserts! (> quantity-reserved u0) ERR-INVALID-QUANTITY)
    (asserts! (>= payment-amount (/ (* quantity-reserved (get estimated-value harvest-data)) (get estimated-quantity harvest-data))) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer payment to contract
    (try! (stx-transfer? payment-amount tx-sender (as-contract tx-sender)))
    
    ;; Record consumer purchase
    (map-set consumer-purchases
      { harvest-id: harvest-id, consumer: tx-sender }
      {
        quantity-reserved: quantity-reserved,
        amount-paid: payment-amount,
        delivery-address: delivery-address,
        special-requirements: special-requirements,
        purchase-date: block-height,
        delivery-status: "reserved"
      }
    )
    
    ;; Update harvest funding
    (map-set harvests { harvest-id: harvest-id }
      (merge harvest-data { current-funding: (+ current-funding payment-amount) })
    )
    
    (ok true)
  )
)

;; Farmer reports harvest completion and quality
(define-public (complete-harvest
  (harvest-id uint)
  (actual-quantity uint)
  (quality-grade uint))
  (let (
    (harvest-data (unwrap! (map-get? harvests { harvest-id: harvest-id }) ERR-HARVEST-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get farmer harvest-data)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status harvest-data) "funding") ERR-INVALID-HARVEST)
    (asserts! (>= block-height (get harvest-date harvest-data)) ERR-HARVEST-EXPIRED)
    (asserts! (<= quality-grade u5) ERR-INVALID-HARVEST) ;; Quality grade 1-5
    
    ;; Update harvest status
    (map-set harvests { harvest-id: harvest-id }
      (merge harvest-data { status: "completed" })
    )
    
    ;; Create settlement record
    (map-set harvest-settlements { harvest-id: harvest-id }
      {
        actual-quantity: actual-quantity,
        actual-quality-grade: quality-grade,
        settlement-date: block-height,
        total-distributed: u0,
        platform-fees-collected: u0,
        farmer-payment: u0,
        consumer-refunds: u0
      }
    )
    
    (ok true)
  )
)

;; Process settlement and distribute funds
(define-public (process-settlement (harvest-id uint))
  (let (
    (harvest-data (unwrap! (map-get? harvests { harvest-id: harvest-id }) ERR-HARVEST-NOT-FOUND))
    (settlement-data (unwrap! (map-get? harvest-settlements { harvest-id: harvest-id }) ERR-SETTLEMENT-FAILED))
    (total-funds (get current-funding harvest-data))
    (platform-fee (/ (* total-funds (var-get platform-fee-rate)) u10000))
    (distributable-amount (- total-funds platform-fee))
  )
    (asserts! (is-eq (get status harvest-data) "completed") ERR-INVALID-HARVEST)
    (asserts! (is-eq (get total-distributed settlement-data) u0) ERR-SETTLEMENT-FAILED)
    
    ;; Pay farmer (80% of distributable amount)
    (let ((farmer-payment (/ (* distributable-amount u8000) u10000)))
      (try! (as-contract (stx-transfer? farmer-payment tx-sender (get farmer harvest-data))))
      
      ;; Update settlement record
      (map-set harvest-settlements { harvest-id: harvest-id }
        (merge settlement-data {
          total-distributed: distributable-amount,
          platform-fees-collected: platform-fee,
          farmer-payment: farmer-payment,
          consumer-refunds: (- distributable-amount farmer-payment)
        })
      )
      
      ;; Update harvest status
      (map-set harvests { harvest-id: harvest-id }
        (merge harvest-data { status: "settled" })
      )
      
      (ok true)
    )
  )
)

;; Update farmer profile information
(define-public (update-farmer-profile
  (farm-name (string-ascii 128))
  (location (string-ascii 128))
  (organic-cert (optional uint))
  (sustainability-certs (list 10 (string-ascii 64))))
  (begin
    (map-set farmer-profiles { farmer: tx-sender }
      {
        farm-name: farm-name,
        location: location,
        organic-certification: organic-cert,
        sustainability-certifications: sustainability-certs,
        total-harvests-completed: u0,
        reputation-score: u50,
        last-audit-date: block-height
      }
    )
    (ok true)
  )
)

;; Read-only functions

;; Get harvest details
(define-read-only (get-harvest-details (harvest-id uint))
  (map-get? harvests { harvest-id: harvest-id })
)

;; Get consumer purchase details
(define-read-only (get-consumer-purchase (harvest-id uint) (consumer principal))
  (map-get? consumer-purchases { harvest-id: harvest-id, consumer: consumer })
)

;; Get farmer profile
(define-read-only (get-farmer-profile (farmer principal))
  (map-get? farmer-profiles { farmer: farmer })
)

;; Get settlement details
(define-read-only (get-settlement-details (harvest-id uint))
  (map-get? harvest-settlements { harvest-id: harvest-id })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-harvests: (var-get harvest-counter),
    total-tokenized-value: (var-get total-tokenized-value),
    platform-fee-rate: (var-get platform-fee-rate),
    emergency-shutdown: (var-get emergency-shutdown)
  }
)

;; Get funding contributor details
(define-read-only (get-funding-contribution (harvest-id uint) (contributor principal))
  (map-get? funding-contributors { harvest-id: harvest-id, contributor: contributor })
)

;; Calculate expected delivery value for consumer
(define-read-only (calculate-delivery-value (harvest-id uint) (consumer principal))
  (match (map-get? consumer-purchases { harvest-id: harvest-id, consumer: consumer })
    purchase-data (match (map-get? harvests { harvest-id: harvest-id })
      harvest-data (let (
        (quality-multiplier (match (map-get? harvest-settlements { harvest-id: harvest-id })
          settlement (/ (get actual-quality-grade settlement) u5)
          u1
        ))
      )
        (some (/ (* (get amount-paid purchase-data) quality-multiplier) u1))
      )
      none
    )
    none
  )
)

;; Private functions

;; Update farmer reputation based on harvest completion
(define-private (update-farmer-reputation (farmer principal) (performance-score uint))
  (let (
    (current-profile (default-to
      {
        farm-name: "",
        location: "",
        organic-certification: none,
        sustainability-certifications: (list),
        total-harvests-completed: u0,
        reputation-score: u50,
        last-audit-date: u0
      }
      (map-get? farmer-profiles { farmer: farmer })
    ))
    (current-reputation (get reputation-score current-profile))
    (completed-harvests (+ (get total-harvests-completed current-profile) u1))
    (new-reputation (/ (+ (* current-reputation completed-harvests) performance-score) (+ completed-harvests u1)))
  )
    (map-set farmer-profiles { farmer: farmer }
      (merge current-profile {
        total-harvests-completed: completed-harvests,
        reputation-score: new-reputation
      })
    )
    (ok new-reputation)
  )
)

