;; Revenua - Team Revenue Sharing Smart Contract for Stacks
;; Facilitates transparent revenue distribution among team members

;; Constants
(define-constant pool-manager tx-sender)
(define-constant err-manager-only (err u300))
(define-constant err-pool-missing (err u301))
(define-constant err-pool-duplicate (err u302))
(define-constant err-invalid-allocation (err u303))
(define-constant err-invalid-members (err u304))
(define-constant err-permission-denied (err u305))
(define-constant err-balance-too-low (err u306))
(define-constant err-distribution-error (err u307))
(define-constant err-amount-invalid (err u308))

;; Data Variables
(define-data-var pool-sequence uint u0)

;; Data Maps
(define-map revenue-pools
  uint
  {
    organizer: principal,
    team-name: (string-ascii 50),
    operational: bool
  }
)

(define-map pool-members
  { pool-id: uint, member: principal }
  {
    allocation: uint,
    accumulated-revenue: uint
  }
)

(define-map organizer-pools
  { organizer: principal, position: uint }
  uint
)

(define-map organizer-pool-count
  principal
  uint
)

;; Private Functions
(define-private (get-allocation (member-info { member: principal, allocation: uint }))
  (get allocation member-info)
)

(define-private (sum-allocations (member-info { member: principal, allocation: uint }) (running-total uint))
  (+ running-total (get allocation member-info))
)

(define-private (verify-allocation-total (members (list 20 { member: principal, allocation: uint })))
  (is-eq (fold sum-allocations members u0) u10000)
)

(define-private (add-member (member-info { member: principal, allocation: uint }) (context { pool-id: uint, completed: bool }))
  {
    pool-id: (get pool-id context),
    completed: (begin
      (map-set pool-members
        { pool-id: (get pool-id context), member: (get member member-info) }
        {
          allocation: (get allocation member-info),
          accumulated-revenue: u0
        }
      )
      true
    )
  }
)

(define-private (distribute-revenue 
  (member-info { member: principal, allocation: uint })
  (context { pool-id: uint, revenue-total: uint, distributor: principal, completed: bool })
)
  (let
    (
      (member-address (get member member-info))
      (allocation-rate (get allocation member-info))
      (member-share (calculate-share (get revenue-total context) allocation-rate))
      (current-member-info (default-to 
        { allocation: u0, accumulated-revenue: u0 }
        (lookup-member-info (get pool-id context) member-address)
      ))
    )
    {
      pool-id: (get pool-id context),
      revenue-total: (get revenue-total context),
      distributor: (get distributor context),
      completed: (if (> member-share u0)
        (match (stx-transfer? member-share (get distributor context) member-address)
          success-transfer (begin
            (map-set pool-members
              { pool-id: (get pool-id context), member: member-address }
              {
                allocation: allocation-rate,
                accumulated-revenue: (+ (get accumulated-revenue current-member-info) member-share)
              }
            )
            true
          )
          error-transfer false
        )
        true
      )
    }
  )
)

;; Read-Only Functions
(define-read-only (lookup-pool (pool-id uint))
  (map-get? revenue-pools pool-id)
)

(define-read-only (lookup-member-info (pool-id uint) (member principal))
  (map-get? pool-members { pool-id: pool-id, member: member })
)

(define-read-only (lookup-organizer-pool (organizer principal) (position uint))
  (map-get? organizer-pools { organizer: organizer, position: position })
)

(define-read-only (lookup-organizer-pool-count (organizer principal))
  (default-to u0 (map-get? organizer-pool-count organizer))
)

(define-read-only (get-pool-sequence)
  (var-get pool-sequence)
)

(define-read-only (calculate-share (revenue-total uint) (allocation-rate uint))
  (/ (* revenue-total allocation-rate) u10000)
)

;; Public Functions
(define-public (create-pool 
  (team-name (string-ascii 50))
  (members (list 20 { member: principal, allocation: uint }))
)
  (let
    (
      (pool-id (var-get pool-sequence))
      (organizer tx-sender)
      (organizer-count (lookup-organizer-pool-count organizer))
    )
    ;; Validate members list is not empty
    (asserts! (> (len members) u0) err-invalid-members)
    
    ;; Validate allocations sum to 100% (10000 basis points)
    (asserts! (verify-allocation-total members) err-invalid-allocation)
    
    ;; Initialize the pool
    (map-set revenue-pools pool-id
      {
        organizer: organizer,
        team-name: team-name,
        operational: true
      }
    )
    
    ;; Add all members using fold
    (fold add-member members { pool-id: pool-id, completed: true })
    
    ;; Track organizer's pools
    (map-set organizer-pools
      { organizer: organizer, position: organizer-count }
      pool-id
    )
    
    (map-set organizer-pool-count organizer (+ organizer-count u1))
    
    ;; Increment sequence
    (var-set pool-sequence (+ pool-id u1))
    
    (ok pool-id)
  )
)

(define-public (share-revenue
  (pool-id uint)
  (members (list 20 { member: principal, allocation: uint }))
)
  (let
    (
      (pool (unwrap! (lookup-pool pool-id) err-pool-missing))
      (revenue-total (stx-get-balance tx-sender))
    )
    ;; Validate pool exists and is operational
    (asserts! (get operational pool) err-pool-missing)
    
    ;; Validate revenue total
    (asserts! (> revenue-total u0) err-amount-invalid)
    
    ;; Validate allocations
    (asserts! (verify-allocation-total members) err-invalid-allocation)
    
    ;; Distribute to all members
    (ok (get completed (fold distribute-revenue 
      members 
      { pool-id: pool-id, revenue-total: revenue-total, distributor: tx-sender, completed: true }
    )))
  )
)

(define-public (share-revenue-specified
  (pool-id uint)
  (revenue-total uint)
  (members (list 20 { member: principal, allocation: uint }))
)
  (let
    (
      (pool (unwrap! (lookup-pool pool-id) err-pool-missing))
    )
    ;; Validate pool exists and is operational
    (asserts! (get operational pool) err-pool-missing)
    
    ;; Validate revenue total
    (asserts! (> revenue-total u0) err-amount-invalid)
    
    ;; Validate distributor has sufficient balance
    (asserts! (>= (stx-get-balance tx-sender) revenue-total) err-balance-too-low)
    
    ;; Validate allocations
    (asserts! (verify-allocation-total members) err-invalid-allocation)
    
    ;; Distribute to all members
    (ok (get completed (fold distribute-revenue 
      members 
      { pool-id: pool-id, revenue-total: revenue-total, distributor: tx-sender, completed: true }
    )))
  )
)

(define-public (toggle-pool-operational (pool-id uint))
  (let
    (
      (pool (unwrap! (lookup-pool pool-id) err-pool-missing))
    )
    ;; Only organizer can toggle
    (asserts! (is-eq tx-sender (get organizer pool)) err-permission-denied)
    
    (ok (map-set revenue-pools pool-id
      (merge pool { operational: (not (get operational pool)) })
    ))
  )
)

(define-public (adjust-member-allocation
  (pool-id uint)
  (member principal)
  (new-allocation uint)
)
  (let
    (
      (pool (unwrap! (lookup-pool pool-id) err-pool-missing))
      (member-info (unwrap! (lookup-member-info pool-id member) err-pool-missing))
    )
    ;; Only organizer can adjust
    (asserts! (is-eq tx-sender (get organizer pool)) err-permission-denied)
    
    ;; Validate allocation
    (asserts! (<= new-allocation u10000) err-invalid-allocation)
    
    (ok (map-set pool-members
      { pool-id: pool-id, member: member }
      (merge member-info { allocation: new-allocation })
    ))
  )
)