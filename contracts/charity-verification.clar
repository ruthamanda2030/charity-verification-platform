;; Charity Verification Platform Smart Contract
;; A decentralized platform for vetting and rating charitable organizations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-not-authorized (err u103))
(define-constant err-invalid-rating (err u104))
(define-constant err-charity-not-approved (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-already-rated (err u107))
(define-constant err-not-auditor (err u108))
(define-constant err-self-rating (err u109))
(define-constant err-invalid-parameters (err u110))

;; Data Variables
(define-data-var charity-id-nonce uint u0)
(define-data-var activity-id-nonce uint u0)
(define-data-var rating-id-nonce uint u0)
(define-data-var auditor-count uint u0)

;; Data Maps
(define-map charities
  principal
  {
    charity-id: uint,
    name: (string-ascii 100),
    description: (string-ascii 500),
    registration-block: uint,
    is-approved: bool,
    total-donations: uint,
    total-expenditures: uint,
    reputation-score: uint,
    rating-count: uint,
    cumulative-rating: uint,
    is-flagged: bool
  }
)

(define-map auditors
  principal
  {
    auditor-id: uint,
    registration-block: uint,
    is-verified: bool,
    ratings-submitted: uint,
    reputation-points: uint,
    total-accuracy-score: uint
  }
)

(define-map activities
  uint
  {
    charity: principal,
    activity-type: (string-ascii 50),
    amount: uint,
    description: (string-ascii 300),
    timestamp: uint,
    is-verified: bool,
    verification-count: uint
  }
)

(define-map ratings
  { charity: principal, auditor: principal }
  {
    rating-id: uint,
    transparency-score: uint,
    impact-score: uint,
    efficiency-score: uint,
    governance-score: uint,
    overall-score: uint,
    timestamp: uint,
    comments: (string-ascii 500)
  }
)

(define-map activity-verifications
  { activity-id: uint, auditor: principal }
  { verified: bool, timestamp: uint }
)

(define-map charity-flags
  { charity: principal, flagger: principal }
  {
    flag-id: uint,
    reason: (string-ascii 300),
    timestamp: uint,
    is-resolved: bool
  }
)

(define-map charity-milestones
  uint
  {
    charity: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    target-amount: uint,
    achieved-amount: uint,
    completion-status: bool,
    timestamp: uint
  }
)

;; Private Functions
(define-private (calculate-overall-rating (transparency uint) (impact uint) (efficiency uint) (governance uint))
  (/ (+ transparency impact efficiency governance) u4)
)

(define-private (update-charity-reputation (charity principal) (new-rating uint))
  (let
    (
      (charity-data (unwrap! (map-get? charities charity) false))
      (current-cumulative (get cumulative-rating charity-data))
      (current-count (get rating-count charity-data))
      (new-cumulative (+ current-cumulative new-rating))
      (new-count (+ current-count u1))
      (new-reputation (/ new-cumulative new-count))
    )
    (map-set charities charity
      (merge charity-data {
        cumulative-rating: new-cumulative,
        rating-count: new-count,
        reputation-score: new-reputation
      })
    )
    true
  )
)

;; Public Functions - Charity Management
(define-public (register-charity (name (string-ascii 100)) (description (string-ascii 500)))
  (let
    (
      (caller tx-sender)
      (new-id (+ (var-get charity-id-nonce) u1))
    )
    (asserts! (is-none (map-get? charities caller)) err-already-exists)
    (asserts! (> (len name) u0) err-invalid-parameters)
    (map-set charities caller {
      charity-id: new-id,
      name: name,
      description: description,
      registration-block: stacks-block-height,
      is-approved: false,
      total-donations: u0,
      total-expenditures: u0,
      reputation-score: u50,
      rating-count: u0,
      cumulative-rating: u0,
      is-flagged: false
    })
    (var-set charity-id-nonce new-id)
    (ok new-id)
  )
)

(define-public (approve-charity (charity principal))
  (let
    (
      (charity-data (unwrap! (map-get? charities charity) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set charities charity
      (merge charity-data { is-approved: true })
    )
    (ok true)
  )
)

(define-public (update-charity-info (name (string-ascii 100)) (description (string-ascii 500)))
  (let
    (
      (charity-data (unwrap! (map-get? charities tx-sender) err-not-found))
    )
    (asserts! (get is-approved charity-data) err-charity-not-approved)
    (asserts! (> (len name) u0) err-invalid-parameters)
    (map-set charities tx-sender
      (merge charity-data {
        name: name,
        description: description
      })
    )
    (ok true)
  )
)

;; Public Functions - Auditor Management
(define-public (register-auditor)
  (let
    (
      (caller tx-sender)
      (new-id (+ (var-get auditor-count) u1))
    )
    (asserts! (is-none (map-get? auditors caller)) err-already-exists)
    (map-set auditors caller {
      auditor-id: new-id,
      registration-block: stacks-block-height,
      is-verified: false,
      ratings-submitted: u0,
      reputation-points: u0,
      total-accuracy-score: u0
    })
    (var-set auditor-count new-id)
    (ok new-id)
  )
)

(define-public (verify-auditor (auditor principal))
  (let
    (
      (auditor-data (unwrap! (map-get? auditors auditor) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set auditors auditor
      (merge auditor-data { is-verified: true, reputation-points: u100 })
    )
    (ok true)
  )
)

;; Public Functions - Activity Logging
(define-public (log-donation-received (amount uint) (description (string-ascii 300)))
  (let
    (
      (charity-data (unwrap! (map-get? charities tx-sender) err-not-found))
      (new-activity-id (+ (var-get activity-id-nonce) u1))
    )
    (asserts! (get is-approved charity-data) err-charity-not-approved)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set activities new-activity-id {
      charity: tx-sender,
      activity-type: "donation-received",
      amount: amount,
      description: description,
      timestamp: stacks-block-height,
      is-verified: false,
      verification-count: u0
    })
    (map-set charities tx-sender
      (merge charity-data {
        total-donations: (+ (get total-donations charity-data) amount)
      })
    )
    (var-set activity-id-nonce new-activity-id)
    (ok new-activity-id)
  )
)

(define-public (log-expenditure (amount uint) (description (string-ascii 300)))
  (let
    (
      (charity-data (unwrap! (map-get? charities tx-sender) err-not-found))
      (new-activity-id (+ (var-get activity-id-nonce) u1))
    )
    (asserts! (get is-approved charity-data) err-charity-not-approved)
    (asserts! (> amount u0) err-invalid-amount)
    (map-set activities new-activity-id {
      charity: tx-sender,
      activity-type: "expenditure",
      amount: amount,
      description: description,
      timestamp: stacks-block-height,
      is-verified: false,
      verification-count: u0
    })
    (map-set charities tx-sender
      (merge charity-data {
        total-expenditures: (+ (get total-expenditures charity-data) amount)
      })
    )
    (var-set activity-id-nonce new-activity-id)
    (ok new-activity-id)
  )
)

(define-public (submit-milestone (title (string-ascii 100)) (description (string-ascii 500)) (target-amount uint))
  (let
    (
      (charity-data (unwrap! (map-get? charities tx-sender) err-not-found))
      (milestone-id (+ (var-get activity-id-nonce) u1))
    )
    (asserts! (get is-approved charity-data) err-charity-not-approved)
    (asserts! (> target-amount u0) err-invalid-amount)
    (asserts! (> (len title) u0) err-invalid-parameters)
    (map-set charity-milestones milestone-id {
      charity: tx-sender,
      title: title,
      description: description,
      target-amount: target-amount,
      achieved-amount: u0,
      completion-status: false,
      timestamp: stacks-block-height
    })
    (ok milestone-id)
  )
)

(define-public (update-milestone-progress (milestone-id uint) (achieved-amount uint))
  (let
    (
      (milestone-data (unwrap! (map-get? charity-milestones milestone-id) err-not-found))
      (charity-data (unwrap! (map-get? charities tx-sender) err-not-found))
    )
    (asserts! (is-eq (get charity milestone-data) tx-sender) err-not-authorized)
    (asserts! (get is-approved charity-data) err-charity-not-approved)
    (map-set charity-milestones milestone-id
      (merge milestone-data {
        achieved-amount: achieved-amount,
        completion-status: (>= achieved-amount (get target-amount milestone-data))
      })
    )
    (ok true)
  )
)

;; Public Functions - Rating and Verification
(define-public (submit-rating 
  (charity principal) 
  (transparency uint) 
  (impact uint) 
  (efficiency uint) 
  (governance uint)
  (comments (string-ascii 500))
)
  (let
    (
      (auditor-data (unwrap! (map-get? auditors tx-sender) err-not-auditor))
      (charity-data (unwrap! (map-get? charities charity) err-not-found))
      (overall (calculate-overall-rating transparency impact efficiency governance))
      (new-rating-id (+ (var-get rating-id-nonce) u1))
    )
    (asserts! (get is-verified auditor-data) err-not-authorized)
    (asserts! (get is-approved charity-data) err-charity-not-approved)
    (asserts! (not (is-eq tx-sender charity)) err-self-rating)
    (asserts! (and (<= transparency u100) (<= impact u100) (<= efficiency u100) (<= governance u100)) err-invalid-rating)
    (asserts! (is-none (map-get? ratings { charity: charity, auditor: tx-sender })) err-already-rated)
    
    (map-set ratings { charity: charity, auditor: tx-sender } {
      rating-id: new-rating-id,
      transparency-score: transparency,
      impact-score: impact,
      efficiency-score: efficiency,
      governance-score: governance,
      overall-score: overall,
      timestamp: stacks-block-height,
      comments: comments
    })
    
    (map-set auditors tx-sender
      (merge auditor-data {
        ratings-submitted: (+ (get ratings-submitted auditor-data) u1),
        reputation-points: (+ (get reputation-points auditor-data) u10)
      })
    )
    
    (update-charity-reputation charity overall)
    (var-set rating-id-nonce new-rating-id)
    (ok new-rating-id)
  )
)

(define-public (verify-activity (activity-id uint))
  (let
    (
      (auditor-data (unwrap! (map-get? auditors tx-sender) err-not-auditor))
      (activity-data (unwrap! (map-get? activities activity-id) err-not-found))
    )
    (asserts! (get is-verified auditor-data) err-not-authorized)
    (asserts! (is-none (map-get? activity-verifications { activity-id: activity-id, auditor: tx-sender })) err-already-exists)
    
    (map-set activity-verifications { activity-id: activity-id, auditor: tx-sender } {
      verified: true,
      timestamp: stacks-block-height
    })
    
    (map-set activities activity-id
      (merge activity-data {
        verification-count: (+ (get verification-count activity-data) u1),
        is-verified: (>= (+ (get verification-count activity-data) u1) u3)
      })
    )
    
    (ok true)
  )
)

(define-public (flag-suspicious-activity (charity principal) (reason (string-ascii 300)))
  (let
    (
      (auditor-data (unwrap! (map-get? auditors tx-sender) err-not-auditor))
      (charity-data (unwrap! (map-get? charities charity) err-not-found))
      (flag-id (+ (var-get rating-id-nonce) u1))
    )
    (asserts! (get is-verified auditor-data) err-not-authorized)
    (asserts! (> (len reason) u0) err-invalid-parameters)
    
    (map-set charity-flags { charity: charity, flagger: tx-sender } {
      flag-id: flag-id,
      reason: reason,
      timestamp: stacks-block-height,
      is-resolved: false
    })
    
    (map-set charities charity
      (merge charity-data { is-flagged: true })
    )
    
    (ok flag-id)
  )
)

(define-public (resolve-flag (charity principal) (flagger principal))
  (let
    (
      (flag-data (unwrap! (map-get? charity-flags { charity: charity, flagger: flagger }) err-not-found))
      (charity-data (unwrap! (map-get? charities charity) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set charity-flags { charity: charity, flagger: flagger }
      (merge flag-data { is-resolved: true })
    )
    
    (map-set charities charity
      (merge charity-data { is-flagged: false })
    )
    
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-charity-info (charity principal))
  (ok (map-get? charities charity))
)

(define-read-only (get-charity-rating (charity principal))
  (let
    (
      (charity-data (unwrap! (map-get? charities charity) err-not-found))
    )
    (ok {
      reputation-score: (get reputation-score charity-data),
      rating-count: (get rating-count charity-data),
      is-flagged: (get is-flagged charity-data)
    })
  )
)

(define-read-only (get-auditor-info (auditor principal))
  (ok (map-get? auditors auditor))
)

(define-read-only (get-activity-info (activity-id uint))
  (ok (map-get? activities activity-id))
)

(define-read-only (get-rating-details (charity principal) (auditor principal))
  (ok (map-get? ratings { charity: charity, auditor: auditor }))
)

(define-read-only (get-milestone-info (milestone-id uint))
  (ok (map-get? charity-milestones milestone-id))
)

(define-read-only (get-charity-financial-summary (charity principal))
  (let
    (
      (charity-data (unwrap! (map-get? charities charity) err-not-found))
    )
    (ok {
      total-donations: (get total-donations charity-data),
      total-expenditures: (get total-expenditures charity-data),
      net-balance: (- (get total-donations charity-data) (get total-expenditures charity-data))
    })
  )
)

(define-read-only (is-charity-approved (charity principal))
  (match (map-get? charities charity)
    charity-data (ok (get is-approved charity-data))
    err-not-found
  )
)

(define-read-only (is-auditor-verified (auditor principal))
  (match (map-get? auditors auditor)
    auditor-data (ok (get is-verified auditor-data))
    err-not-found
  )
)

(define-read-only (get-auditor-stats (auditor principal))
  (let
    (
      (auditor-data (unwrap! (map-get? auditors auditor) err-not-found))
    )
    (ok {
      ratings-submitted: (get ratings-submitted auditor-data),
      reputation-points: (get reputation-points auditor-data),
      average-accuracy: (if (> (get ratings-submitted auditor-data) u0)
        (/ (get total-accuracy-score auditor-data) (get ratings-submitted auditor-data))
        u0
      )
    })
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-charities: (var-get charity-id-nonce),
    total-auditors: (var-get auditor-count),
    total-activities: (var-get activity-id-nonce),
    total-ratings: (var-get rating-id-nonce)
  })
)

;; title: charity-verification
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

