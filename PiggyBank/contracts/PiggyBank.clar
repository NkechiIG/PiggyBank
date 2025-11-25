;; PiggyBank - Progressive Wealth Accumulation Protocol
;; A smart contract for structured savings with incentive rewards

;; Constants
(define-constant protocol-owner tx-sender)
(define-constant err-owner-privileged (err u100))
(define-constant err-account-not-found (err u101))
(define-constant err-account-already-exists (err u102))
(define-constant err-balance-too-low (err u103))
(define-constant err-parameter-invalid (err u104))
(define-constant err-account-suspended (err u105))
(define-constant err-permission-denied (err u106))

;; Data Variables
(define-data-var registered-accounts-total uint u0)
(define-data-var exit-penalty-points uint u100) ;; 1% = 100 basis points

;; Data Maps
(define-map piggy-accounts
  { owner: principal }
  {
    account-nickname: (string-ascii 50),
    objective-sum: uint,
    balance-locked: uint,
    periodic-installment: uint,
    installment-cycle-blocks: uint, ;; blocks between periodic deposits
    most-recent-deposit-block: uint,
    account-opened-block: uint,
    account-operational: bool,
    reinvest-bonuses: bool
  }
)

(define-map owner-activity-stats
  { owner: principal }
  { 
    all-time-deposits: uint,
    all-time-exits: uint,
    bonus-accumulation: uint
  }
)

(define-map activity-journal
  { owner: principal, record-number: uint }
  {
    record-sum: uint,
    block-timestamp: uint,
    activity-classification: (string-ascii 20) ;; "manual", "recurring", "reward"
  }
)

(define-map owner-record-tracker
  { owner: principal }
  { record-counter: uint }
)

;; Read-only functions
(define-read-only (lookup-piggy-account (owner principal))
  (map-get? piggy-accounts { owner: owner })
)

(define-read-only (lookup-owner-stats (owner principal))
  (default-to 
    { all-time-deposits: u0, all-time-exits: u0, bonus-accumulation: u0 }
    (map-get? owner-activity-stats { owner: owner })
  )
)

(define-read-only (lookup-activity-record (owner principal) (record-number uint))
  (map-get? activity-journal { owner: owner, record-number: record-number })
)

(define-read-only (lookup-exit-penalty)
  (var-get exit-penalty-points)
)

(define-read-only (calculate-objective-completion (owner principal))
  (let (
    (account (unwrap! (lookup-piggy-account owner) (err err-account-not-found)))
  )
    (ok {
      percentage-complete: (/ (* (get balance-locked account) u10000) (get objective-sum account)),
      gap-remaining: (- (get objective-sum account) (get balance-locked account))
    })
  )
)

(define-read-only (lookup-owner-record-count (owner principal))
  (default-to 
    { record-counter: u0 }
    (map-get? owner-record-tracker { owner: owner })
  )
)

(define-read-only (lookup-chain-block-height)
  stacks-block-height
)

;; Public functions
(define-public (open-piggy-account 
  (account-nickname (string-ascii 50))
  (objective-sum uint)
  (periodic-installment uint)
  (installment-cycle-blocks uint)
  (reinvest-bonuses bool)
)
  (let (
    (pre-existing-account (lookup-piggy-account tx-sender))
    (opening-block stacks-block-height)
  )
    (asserts! (is-none pre-existing-account) err-account-already-exists)
    (asserts! (> objective-sum u0) err-parameter-invalid)
    
    (map-set piggy-accounts
      { owner: tx-sender }
      {
        account-nickname: account-nickname,
        objective-sum: objective-sum,
        balance-locked: u0,
        periodic-installment: periodic-installment,
        installment-cycle-blocks: installment-cycle-blocks,
        most-recent-deposit-block: opening-block,
        account-opened-block: opening-block,
        account-operational: true,
        reinvest-bonuses: reinvest-bonuses
      }
    )
    
    (var-set registered-accounts-total (+ (var-get registered-accounts-total) u1))
    (ok true)
  )
)

(define-public (lock-funds (sum-to-lock uint))
  (let (
    (account (unwrap! (lookup-piggy-account tx-sender) err-account-not-found))
    (stats (lookup-owner-stats tx-sender))
    (record-id (get record-counter (lookup-owner-record-count tx-sender)))
    (present-block stacks-block-height)
  )
    (asserts! (> sum-to-lock u0) err-parameter-invalid)
    (asserts! (get account-operational account) err-account-suspended)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? sum-to-lock tx-sender (as-contract tx-sender)))
    
    ;; Update piggy account
    (map-set piggy-accounts
      { owner: tx-sender }
      (merge account {
        balance-locked: (+ (get balance-locked account) sum-to-lock),
        most-recent-deposit-block: present-block
      })
    )
    
    ;; Update owner activity stats
    (map-set owner-activity-stats
      { owner: tx-sender }
      (merge stats {
        all-time-deposits: (+ (get all-time-deposits stats) sum-to-lock)
      })
    )
    
    ;; Record activity in journal
    (map-set activity-journal
      { owner: tx-sender, record-number: record-id }
      {
        record-sum: sum-to-lock,
        block-timestamp: present-block,
        activity-classification: "manual"
      }
    )
    
    ;; Increment record tracker
    (map-set owner-record-tracker
      { owner: tx-sender }
      { record-counter: (+ record-id u1) }
    )
    
    (ok true)
  )
)

(define-public (release-funds (sum-to-release uint))
  (let (
    (account (unwrap! (lookup-piggy-account tx-sender) err-account-not-found))
    (stats (lookup-owner-stats tx-sender))
    (penalty (/ (* sum-to-release (var-get exit-penalty-points)) u10000))
    (disbursement-net (- sum-to-release penalty))
  )
    (asserts! (> sum-to-release u0) err-parameter-invalid)
    (asserts! (>= (get balance-locked account) sum-to-release) err-balance-too-low)
    
    ;; Transfer STX from contract to owner (minus penalty)
    (try! (as-contract (stx-transfer? disbursement-net tx-sender tx-sender)))
    
    ;; Update piggy account
    (map-set piggy-accounts
      { owner: tx-sender }
      (merge account {
        balance-locked: (- (get balance-locked account) sum-to-release)
      })
    )
    
    ;; Update owner activity stats
    (map-set owner-activity-stats
      { owner: tx-sender }
      (merge stats {
        all-time-exits: (+ (get all-time-exits stats) sum-to-release)
      })
    )
    
    (ok disbursement-net)
  )
)

(define-public (modify-objective-sum (updated-objective uint))
  (let (
    (account (unwrap! (lookup-piggy-account tx-sender) err-account-not-found))
  )
    (asserts! (> updated-objective u0) err-parameter-invalid)
    
    (map-set piggy-accounts
      { owner: tx-sender }
      (merge account { objective-sum: updated-objective })
    )
    (ok true)
  )
)

(define-public (toggle-account-operations)
  (let (
    (account (unwrap! (lookup-piggy-account tx-sender) err-account-not-found))
  )
    (map-set piggy-accounts
      { owner: tx-sender }
      (merge account { account-operational: (not (get account-operational account)) })
    )
    (ok (not (get account-operational account)))
  )
)

(define-public (grant-incentive-bonus (receiver principal) (bonus-sum uint))
  (let (
    (account (unwrap! (lookup-piggy-account receiver) err-account-not-found))
    (stats (lookup-owner-stats receiver))
    (record-id (get record-counter (lookup-owner-record-count receiver)))
    (present-block stacks-block-height)
  )
    (asserts! (is-eq tx-sender protocol-owner) err-owner-privileged)
    (asserts! (> bonus-sum u0) err-parameter-invalid)
    
    ;; Update piggy account
    (map-set piggy-accounts
      { owner: receiver }
      (merge account {
        balance-locked: (+ (get balance-locked account) bonus-sum)
      })
    )
    
    ;; Update owner activity stats with bonuses
    (map-set owner-activity-stats
      { owner: receiver }
      (merge stats {
        bonus-accumulation: (+ (get bonus-accumulation stats) bonus-sum)
      })
    )
    
    ;; Record as bonus activity
    (map-set activity-journal
      { owner: receiver, record-number: record-id }
      {
        record-sum: bonus-sum,
        block-timestamp: present-block,
        activity-classification: "reward"
      }
    )
    
    (map-set owner-record-tracker
      { owner: receiver }
      { record-counter: (+ record-id u1) }
    )
    
    (ok true)
  )
)

;; Admin functions
(define-public (reconfigure-exit-penalty (updated-penalty uint))
  (begin
    (asserts! (is-eq tx-sender protocol-owner) err-owner-privileged)
    (asserts! (<= updated-penalty u1000) err-parameter-invalid) ;; Max 10%
    (var-set exit-penalty-points updated-penalty)
    (ok true)
  )
)