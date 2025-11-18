(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INVALID_AMOUNT (err u101))
(define-constant ERR_BOND_NOT_FOUND (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_BOND_MATURE (err u104))
(define-constant ERR_ALREADY_CLAIMED (err u105))

(define-constant ERR_TRANSFER_FAILED (err u107))

(define-data-var emergency-pause bool false)
(define-data-var pause-initiated-at uint u0)
(define-data-var pause-vote-count uint u0)
(define-data-var pause-vote-value uint u0)
(define-data-var last-pause-block uint u0)
(define-constant PAUSE_THRESHOLD u30)
(define-constant PAUSE_COOLDOWN u144)
(define-constant PAUSE_DURATION u1008)

(define-data-var bond-counter uint u0)
(define-data-var total-bonds-issued uint u0)
(define-data-var contract-balance uint u0)

(define-map bonds 
  { bond-id: uint }
  { 
    holder: principal,
    principal-amount: uint,
    yield-rate: uint,
    maturity-block: uint,
    issue-block: uint,
    last-claim-block: uint,
    is-active: bool
  }
)

(define-map user-bonds 
  { user: principal }
  { bond-ids: (list 50 uint) }
)

(define-map community-pools
  { pool-id: uint }
  {
    name: (string-ascii 50),
    total-raised: uint,
    target-amount: uint,
    yield-rate: uint,
    maturity-blocks: uint,
    is-active: bool
  }
)

(define-data-var pool-counter uint u0)

(define-public (create-community-pool (name (string-ascii 50)) (target-amount uint) (yield-rate uint) (maturity-blocks uint))
  (let 
    (
      (pool-id (+ (var-get pool-counter) u1))
    )
    (asserts! (> target-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (> yield-rate u0) ERR_INVALID_AMOUNT)
    (asserts! (> maturity-blocks u0) ERR_INVALID_AMOUNT)
    
    (map-set community-pools 
      { pool-id: pool-id }
      {
        name: name,
        total-raised: u0,
        target-amount: target-amount,
        yield-rate: yield-rate,
        maturity-blocks: maturity-blocks,
        is-active: true
      }
    )
    (var-set pool-counter pool-id)
    (ok pool-id)
  )
)

(define-public (issue-bond (principal-amount uint) (yield-rate uint) (maturity-blocks uint))
  (let 
    (
      (bond-id (+ (var-get bond-counter) u1))
      (current-block stacks-block-height)
      (maturity-block (+ current-block maturity-blocks))
    )
    (asserts! (> principal-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (> yield-rate u0) ERR_INVALID_AMOUNT)
    (asserts! (> maturity-blocks u0) ERR_INVALID_AMOUNT)
    
    (try! (stx-transfer? principal-amount tx-sender (as-contract tx-sender)))
    
    (map-set bonds 
      { bond-id: bond-id }
      {
        holder: tx-sender,
        principal-amount: principal-amount,
        yield-rate: yield-rate,
        maturity-block: maturity-block,
        issue-block: current-block,
        last-claim-block: current-block,
        is-active: true
      }
    )
    
    (let 
      (
        (existing-bonds (default-to { bond-ids: (list) } (map-get? user-bonds { user: tx-sender })))
        (updated-bonds (unwrap! (as-max-len? (append (get bond-ids existing-bonds) bond-id) u50) ERR_INVALID_AMOUNT))
      )
      (map-set user-bonds { user: tx-sender } { bond-ids: updated-bonds })
    )
    
    (var-set bond-counter bond-id)
    (var-set total-bonds-issued (+ (var-get total-bonds-issued) u1))
    (var-set contract-balance (+ (var-get contract-balance) principal-amount))
    (ok bond-id)
  )
)

(define-public (claim-yield (bond-id uint))
  (let 
    (
      (bond-data (unwrap! (map-get? bonds { bond-id: bond-id }) ERR_BOND_NOT_FOUND))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get holder bond-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active bond-data) ERR_BOND_NOT_FOUND)
    (asserts! (< current-block (get maturity-block bond-data)) ERR_BOND_MATURE)
    
    (let 
      (
        (blocks-since-claim (- current-block (get last-claim-block bond-data)))
        (yield-amount (/ (* (get principal-amount bond-data) (get yield-rate bond-data) blocks-since-claim) u1000000))
      )
      (asserts! (> yield-amount u0) ERR_INVALID_AMOUNT)
      (asserts! (<= yield-amount (var-get contract-balance)) ERR_INSUFFICIENT_FUNDS)
      
      (try! (as-contract (stx-transfer? yield-amount tx-sender tx-sender)))
      
      (map-set bonds 
        { bond-id: bond-id }
        (merge bond-data { last-claim-block: current-block })
      )
      
      (var-set contract-balance (- (var-get contract-balance) yield-amount))
      (ok yield-amount)
    )
  )
)

(define-public (redeem-bond (bond-id uint))
  (let 
    (
      (bond-data (unwrap! (map-get? bonds { bond-id: bond-id }) ERR_BOND_NOT_FOUND))
      (current-block stacks-block-height)
    )
    (asserts! (is-eq (get holder bond-data) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active bond-data) ERR_BOND_NOT_FOUND)
    (asserts! (>= current-block (get maturity-block bond-data)) (err u106))
    
    (let 
      (
        (principal-amount (get principal-amount bond-data))
      )
      (try! (as-contract (stx-transfer? principal-amount tx-sender tx-sender)))
      
      (map-set bonds 
        { bond-id: bond-id }
        (merge bond-data { is-active: false })
      )
      
      (var-set contract-balance (- (var-get contract-balance) principal-amount))
      (ok principal-amount)
    )
  )
)

(define-read-only (get-bond (bond-id uint))
  (map-get? bonds { bond-id: bond-id })
)

(define-read-only (get-user-bonds (user principal))
  (map-get? user-bonds { user: user })
)

(define-read-only (get-community-pool (pool-id uint))
  (map-get? community-pools { pool-id: pool-id })
)

(define-read-only (calculate-yield (bond-id uint))
  (let 
    (
      (bond-data (unwrap! (map-get? bonds { bond-id: bond-id }) ERR_BOND_NOT_FOUND))
      (current-block stacks-block-height)
    )
    (if (>= current-block (get maturity-block bond-data))
      (ok u0)
      (let 
        (
          (blocks-since-claim (- current-block (get last-claim-block bond-data)))
          (yield-amount (/ (* (get principal-amount bond-data) (get yield-rate bond-data) blocks-since-claim) u1000000))
        )
        (ok yield-amount)
      )
    )
  )
)

(define-read-only (get-contract-stats)
  {
    total-bonds: (var-get total-bonds-issued),
    contract-balance: (var-get contract-balance),
    active-pools: (var-get pool-counter)
  }
)

(define-map transfer-history
  { bond-id: uint, transfer-count: uint }
  {
    from: principal,
    to: principal,
    transfer-block: uint,
    yield-at-transfer: uint
  }
)

(define-data-var transfer-counter uint u0)

(define-public (transfer-bond (bond-id uint) (new-holder principal))
  (let
    (
      (bond-data (unwrap! (map-get? bonds { bond-id: bond-id }) ERR_BOND_NOT_FOUND))
      (current-block stacks-block-height)
      (current-holder (get holder bond-data))
    )
    (asserts! (is-eq current-holder tx-sender) ERR_UNAUTHORIZED)
    (asserts! (get is-active bond-data) ERR_BOND_NOT_FOUND)
    (asserts! (not (is-eq current-holder new-holder)) ERR_INVALID_AMOUNT)
    (asserts! (< current-block (get maturity-block bond-data)) ERR_BOND_MATURE)
    
    (let
      (
        (yield-amount (unwrap! (calculate-yield bond-id) ERR_INVALID_AMOUNT))
        (transfer-id (+ (var-get transfer-counter) u1))
      )
      (map-set bonds
        { bond-id: bond-id }
        (merge bond-data { holder: new-holder, last-claim-block: current-block })
      )
      
      (map-set transfer-history
        { bond-id: bond-id, transfer-count: transfer-id }
        {
          from: current-holder,
          to: new-holder,
          transfer-block: current-block,
          yield-at-transfer: yield-amount
        }
      )
      
      (var-set transfer-counter transfer-id)
      (ok { bond-id: bond-id, new-holder: new-holder, yield-transferred: yield-amount })
    )
  )
)

(define-read-only (get-transfer-history (bond-id uint) (transfer-count uint))
  (map-get? transfer-history { bond-id: bond-id, transfer-count: transfer-count })
)


(define-map pause-voters
  { voter: principal }
  { voted: bool, vote-block: uint, bond-value: uint }
)

(define-map pause-events
  { event-id: uint }
  { initiated-by: principal, pause-block: uint, unpause-block: uint, total-votes: uint }
)

(define-data-var pause-event-counter uint u0)

(define-public (vote-emergency-pause)
  (let
    (
      (voter-bonds (default-to { bond-ids: (list) } (map-get? user-bonds { user: tx-sender })))
      (voter-data (map-get? pause-voters { voter: tx-sender }))
      (current-block stacks-block-height)
      (total-value (fold calculate-bonds-value (get bond-ids voter-bonds) u0))
    )
    (asserts! (> total-value u0) ERR_UNAUTHORIZED)
    (asserts! (is-none voter-data) ERR_ALREADY_CLAIMED)
    (asserts! (>= (- current-block (var-get last-pause-block)) PAUSE_COOLDOWN) ERR_BOND_MATURE)
    
    (map-set pause-voters { voter: tx-sender } { voted: true, vote-block: current-block, bond-value: total-value })
    (var-set pause-vote-count (+ (var-get pause-vote-count) u1))
    (var-set pause-vote-value (+ (var-get pause-vote-value) total-value))
    
    (let
      (
        (total-bonds-value (var-get contract-balance))
        (vote-percentage (/ (* (var-get pause-vote-value) u100) total-bonds-value))
      )
      (if (>= vote-percentage PAUSE_THRESHOLD)
        (begin
          (var-set emergency-pause true)
          (var-set pause-initiated-at current-block)
          (var-set last-pause-block current-block)
          (let ((event-id (+ (var-get pause-event-counter) u1)))
            (map-set pause-events { event-id: event-id }
              { initiated-by: tx-sender, pause-block: current-block, unpause-block: u0, total-votes: (var-get pause-vote-count) }
            )
            (var-set pause-event-counter event-id)
          )
          (ok { paused: true, vote-percentage: vote-percentage })
        )
        (ok { paused: false, vote-percentage: vote-percentage })
      )
    )
  )
)

(define-public (unpause-operations)
  (let ((current-block stacks-block-height))
    (asserts! (var-get emergency-pause) ERR_BOND_NOT_FOUND)
    (asserts! (>= (- current-block (var-get pause-initiated-at)) PAUSE_DURATION) ERR_BOND_MATURE)
    (var-set emergency-pause false)
    (var-set pause-vote-count u0)
    (var-set pause-vote-value u0)
    (ok true)
  )
)

(define-read-only (get-pause-status)
  {
    is-paused: (var-get emergency-pause),
    pause-block: (var-get pause-initiated-at),
    votes-count: (var-get pause-vote-count),
    votes-value: (var-get pause-vote-value)
  }
)

(define-private (calculate-bonds-value (bond-id uint) (acc uint))
  (match (map-get? bonds { bond-id: bond-id })
    bond-data (+ acc (get principal-amount bond-data))
    acc
  )
)