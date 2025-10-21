;; Pareidolia - Esports Tournament Platform
;; A decentralized tournament management system with automated prize distribution
;; Enables trustless esports competitions with transparent reward mechanisms

;; ========================================
;; CONSTANTS & ERROR CODES
;; ========================================

(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_TOURNAMENT_NOT_FOUND (err u101))
(define-constant ERR_TOURNAMENT_FULL (err u102))
(define-constant ERR_ALREADY_REGISTERED (err u103))
(define-constant ERR_REGISTRATION_CLOSED (err u104))
(define-constant ERR_TOURNAMENT_NOT_STARTED (err u105))
(define-constant ERR_TOURNAMENT_ALREADY_STARTED (err u106))
(define-constant ERR_INVALID_PARTICIPANT (err u107))
(define-constant ERR_INVALID_PRIZE_STRUCTURE (err u108))
(define-constant ERR_INSUFFICIENT_BALANCE (err u109))
(define-constant ERR_TOURNAMENT_NOT_FINALIZED (err u110))
(define-constant ERR_ALREADY_FINALIZED (err u111))
(define-constant ERR_INVALID_RANKINGS (err u112))
(define-constant ERR_PRIZE_ALREADY_CLAIMED (err u113))
(define-constant ERR_NOT_ELIGIBLE (err u114))
(define-constant ERR_TOURNAMENT_CANCELLED (err u115))
(define-constant ERR_INVALID_STATUS (err u116))
(define-constant ERR_MINIMUM_PARTICIPANTS (err u117))
(define-constant ERR_INVALID_ENTRY_FEE (err u118))
(define-constant ERR_ORGANIZER_FEE_TOO_HIGH (err u119))

;; Tournament status constants
(define-constant STATUS_OPEN u1)
(define-constant STATUS_ACTIVE u2)
(define-constant STATUS_FINALIZED u3)
(define-constant STATUS_CANCELLED u4)

;; Platform fee (2% in basis points)
(define-constant PLATFORM_FEE_BPS u200)
(define-constant MAX_ORGANIZER_FEE_BPS u1000) ;; Max 10%
(define-constant BASIS_POINTS u10000)

;; ========================================
;; DATA VARIABLES
;; ========================================

(define-data-var tournament-id-nonce uint u0)
(define-data-var platform-treasury principal CONTRACT_OWNER)
(define-data-var platform-paused bool false)

;; ========================================
;; DATA MAPS
;; ========================================

;; Tournament metadata and configuration
(define-map tournaments
  { tournament-id: uint }
  {
    organizer: principal,
    name: (string-ascii 100),
    game-type: (string-ascii 50),
    max-participants: uint,
    current-participants: uint,
    entry-fee: uint,
    prize-pool: uint,
    organizer-fee-bps: uint,
    registration-end-block: uint,
    tournament-start-block: uint,
    status: uint,
    created-at-block: uint
  }
)

;; Tournament participants
(define-map tournament-participants
  { tournament-id: uint, participant: principal }
  {
    registered-at-block: uint,
    team-name: (string-ascii 50),
    has-paid: bool
  }
)

;; Tournament rankings (final placements)
(define-map tournament-rankings
  { tournament-id: uint, participant: principal }
  {
    rank: uint,
    prize-amount: uint,
    claimed: bool
  }
)

;; Prize distribution structure per tournament
(define-map prize-structures
  { tournament-id: uint, rank: uint }
  { percentage-bps: uint }
)

;; Participant list for iteration
(define-map tournament-participant-list
  { tournament-id: uint, index: uint }
  { participant: principal }
)

;; Organizer reputation
(define-map organizer-stats
  { organizer: principal }
  {
    tournaments-created: uint,
    tournaments-completed: uint,
    total-prize-pool: uint
  }
)

;; ========================================
;; PRIVATE FUNCTIONS
;; ========================================

(define-private (calculate-fee (amount uint) (fee-bps uint))
  (/ (* amount fee-bps) BASIS_POINTS)
)

(define-private (validate-prize-structure (tournament-id uint) (total-ranks uint))
  (let
    (
      (total-percentage (fold + 
        (map get-prize-percentage (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10))
        u0))
    )
    (asserts! (<= total-percentage BASIS_POINTS) ERR_INVALID_PRIZE_STRUCTURE)
    (ok true)
  )
)

(define-private (get-prize-percentage (rank uint))
  (default-to u0 
    (get percentage-bps 
      (map-get? prize-structures { tournament-id: u0, rank: rank })))
)

(define-private (update-organizer-stats (organizer principal) (prize-pool uint) (completed bool))
  (let
    (
      (current-stats (default-to 
        { tournaments-created: u0, tournaments-completed: u0, total-prize-pool: u0 }
        (map-get? organizer-stats { organizer: organizer })))
    )
    (map-set organizer-stats
      { organizer: organizer }
      {
        tournaments-created: (+ (get tournaments-created current-stats) u1),
        tournaments-completed: (if completed 
          (+ (get tournaments-completed current-stats) u1)
          (get tournaments-completed current-stats)),
        total-prize-pool: (+ (get total-prize-pool current-stats) prize-pool)
      }
    )
  )
)

;; ========================================
;; READ-ONLY FUNCTIONS
;; ========================================

(define-read-only (get-tournament (tournament-id uint))
  (map-get? tournaments { tournament-id: tournament-id })
)

(define-read-only (get-participant-info (tournament-id uint) (participant principal))
  (map-get? tournament-participants { tournament-id: tournament-id, participant: participant })
)

(define-read-only (get-participant-ranking (tournament-id uint) (participant principal))
  (map-get? tournament-rankings { tournament-id: tournament-id, participant: participant })
)

(define-read-only (get-prize-structure (tournament-id uint) (rank uint))
  (map-get? prize-structures { tournament-id: tournament-id, rank: rank })
)

(define-read-only (get-organizer-stats (organizer principal))
  (map-get? organizer-stats { organizer: organizer })
)

(define-read-only (is-participant (tournament-id uint) (participant principal))
  (is-some (map-get? tournament-participants { tournament-id: tournament-id, participant: participant }))
)

(define-read-only (calculate-prize-amount (tournament-id uint) (rank uint))
  (match (get-tournament tournament-id)
    tournament
    (match (get-prize-structure tournament-id rank)
      prize-struct
      (ok (/ (* (get prize-pool tournament) (get percentage-bps prize-struct)) BASIS_POINTS))
      ERR_INVALID_PRIZE_STRUCTURE
    )
    ERR_TOURNAMENT_NOT_FOUND
  )
)

(define-read-only (get-platform-fees (tournament-id uint))
  (match (get-tournament tournament-id)
    tournament
    (ok (calculate-fee (get prize-pool tournament) PLATFORM_FEE_BPS))
    ERR_TOURNAMENT_NOT_FOUND
  )
)

(define-read-only (get-current-tournament-id)
  (var-get tournament-id-nonce)
)

;; ========================================
;; PUBLIC FUNCTIONS - TOURNAMENT CREATION
;; ========================================

(define-public (create-tournament 
  (name (string-ascii 100))
  (game-type (string-ascii 50))
  (max-participants uint)
  (entry-fee uint)
  (organizer-fee-bps uint)
  (registration-duration uint)
  (tournament-delay uint))
  
  (let
    (
      (new-tournament-id (+ (var-get tournament-id-nonce) u1))
      (registration-end (+ stacks-block-height registration-duration))
      (tournament-start (+ registration-end tournament-delay))
    )
    ;; Validations
    (asserts! (not (var-get platform-paused)) ERR_UNAUTHORIZED)
    (asserts! (> max-participants u1) ERR_MINIMUM_PARTICIPANTS)
    (asserts! (>= entry-fee u0) ERR_INVALID_ENTRY_FEE)
    (asserts! (<= organizer-fee-bps MAX_ORGANIZER_FEE_BPS) ERR_ORGANIZER_FEE_TOO_HIGH)
    
    ;; Create tournament
    (map-set tournaments
      { tournament-id: new-tournament-id }
      {
        organizer: tx-sender,
        name: name,
        game-type: game-type,
        max-participants: max-participants,
        current-participants: u0,
        entry-fee: entry-fee,
        prize-pool: u0,
        organizer-fee-bps: organizer-fee-bps,
        registration-end-block: registration-end,
        tournament-start-block: tournament-start,
        status: STATUS_OPEN,
        created-at-block: stacks-block-height
      }
    )
    
    ;; Update nonce
    (var-set tournament-id-nonce new-tournament-id)
    
    ;; Update organizer stats
    (update-organizer-stats tx-sender u0 false)
    
    (ok new-tournament-id)
  )
)

(define-public (set-prize-structure
  (tournament-id uint)
  (rank uint)
  (percentage-bps uint))
  
  (let
    (
      (tournament (unwrap! (get-tournament tournament-id) ERR_TOURNAMENT_NOT_FOUND))
    )
    ;; Only organizer can set prize structure
    (asserts! (is-eq tx-sender (get organizer tournament)) ERR_UNAUTHORIZED)
    ;; Can only set before tournament starts
    (asserts! (is-eq (get status tournament) STATUS_OPEN) ERR_INVALID_STATUS)
    ;; Validate rank
    (asserts! (and (> rank u0) (<= rank (get max-participants tournament))) ERR_INVALID_RANKINGS)
    
    ;; Set prize structure
    (map-set prize-structures
      { tournament-id: tournament-id, rank: rank }
      { percentage-bps: percentage-bps }
    )
    
    (ok true)
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - REGISTRATION
;; ========================================

(define-public (register-for-tournament
  (tournament-id uint)
  (team-name (string-ascii 50)))
  
  (let
    (
      (tournament (unwrap! (get-tournament tournament-id) ERR_TOURNAMENT_NOT_FOUND))
      (entry-fee (get entry-fee tournament))
    )
    ;; Validations
    (asserts! (is-eq (get status tournament) STATUS_OPEN) ERR_REGISTRATION_CLOSED)
    (asserts! (< stacks-block-height (get registration-end-block tournament)) ERR_REGISTRATION_CLOSED)
    (asserts! (< (get current-participants tournament) (get max-participants tournament)) ERR_TOURNAMENT_FULL)
    (asserts! (not (is-participant tournament-id tx-sender)) ERR_ALREADY_REGISTERED)
    
    ;; Transfer entry fee if required
    (if (> entry-fee u0)
      (try! (stx-transfer? entry-fee tx-sender (as-contract tx-sender)))
      true
    )
    
    ;; Register participant
    (map-set tournament-participants
      { tournament-id: tournament-id, participant: tx-sender }
      {
        registered-at-block: stacks-block-height,
        team-name: team-name,
        has-paid: true
      }
    )
    
    ;; Add to participant list
    (map-set tournament-participant-list
      { tournament-id: tournament-id, index: (get current-participants tournament) }
      { participant: tx-sender }
    )
    
    ;; Update tournament
    (map-set tournaments
      { tournament-id: tournament-id }
      (merge tournament {
        current-participants: (+ (get current-participants tournament) u1),
        prize-pool: (+ (get prize-pool tournament) entry-fee)
      })
    )
    
    (ok true)
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - TOURNAMENT MANAGEMENT
;; ========================================

(define-public (start-tournament (tournament-id uint))
  (let
    (
      (tournament (unwrap! (get-tournament tournament-id) ERR_TOURNAMENT_NOT_FOUND))
    )
    ;; Only organizer can start
    (asserts! (is-eq tx-sender (get organizer tournament)) ERR_UNAUTHORIZED)
    ;; Check status and timing
    (asserts! (is-eq (get status tournament) STATUS_OPEN) ERR_TOURNAMENT_ALREADY_STARTED)
    (asserts! (>= stacks-block-height (get registration-end-block tournament)) ERR_REGISTRATION_CLOSED)
    (asserts! (>= (get current-participants tournament) u2) ERR_MINIMUM_PARTICIPANTS)
    
    ;; Update status
    (map-set tournaments
      { tournament-id: tournament-id }
      (merge tournament { status: STATUS_ACTIVE })
    )
    
    (ok true)
  )
)

(define-public (finalize-tournament
  (tournament-id uint)
  (rankings (list 100 { participant: principal, rank: uint })))
  
  (let
    (
      (tournament (unwrap! (get-tournament tournament-id) ERR_TOURNAMENT_NOT_FOUND))
      (prize-pool (get prize-pool tournament))
      (platform-fee (calculate-fee prize-pool PLATFORM_FEE_BPS))
      (organizer-fee (calculate-fee prize-pool (get organizer-fee-bps tournament)))
      (distributable-pool (- (- prize-pool platform-fee) organizer-fee))
    )
    ;; Only organizer can finalize
    (asserts! (is-eq tx-sender (get organizer tournament)) ERR_UNAUTHORIZED)
    ;; Check status
    (asserts! (is-eq (get status tournament) STATUS_ACTIVE) ERR_INVALID_STATUS)
    
    ;; Process rankings and calculate prizes
    (unwrap! (process-rankings tournament-id rankings distributable-pool) ERR_INVALID_RANKINGS)
    
    ;; Transfer platform fee
    (if (> platform-fee u0)
      (try! (as-contract (stx-transfer? platform-fee tx-sender (var-get platform-treasury))))
      true
    )
    
    ;; Transfer organizer fee
    (if (> organizer-fee u0)
      (try! (as-contract (stx-transfer? organizer-fee tx-sender (get organizer tournament))))
      true
    )
    
    ;; Update tournament status
    (map-set tournaments
      { tournament-id: tournament-id }
      (merge tournament { status: STATUS_FINALIZED })
    )
    
    ;; Update organizer stats
    (update-organizer-stats (get organizer tournament) prize-pool true)
    
    (ok true)
  )
)

(define-private (process-rankings
  (tournament-id uint)
  (rankings (list 100 { participant: principal, rank: uint }))
  (distributable-pool uint))
  
  (begin
    (fold process-single-ranking-with-context rankings 
      { tournament-id: tournament-id, pool: distributable-pool, success: true })
    (ok true)
  )
)

(define-private (process-single-ranking-with-context 
  (ranking { participant: principal, rank: uint })
  (context { tournament-id: uint, pool: uint, success: bool }))
  
  (let
    (
      (tournament-id (get tournament-id context))
      (participant (get participant ranking))
      (rank (get rank ranking))
      (prize-struct (unwrap-panic (get-prize-structure tournament-id rank)))
      (prize-amount (/ (* (get pool context) (get percentage-bps prize-struct)) BASIS_POINTS))
    )
    (map-set tournament-rankings
      { tournament-id: tournament-id, participant: participant }
      {
        rank: rank,
        prize-amount: prize-amount,
        claimed: false
      }
    )
    context
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - PRIZE DISTRIBUTION
;; ========================================

(define-public (claim-prize (tournament-id uint))
  (let
    (
      (tournament (unwrap! (get-tournament tournament-id) ERR_TOURNAMENT_NOT_FOUND))
      (ranking (unwrap! (get-participant-ranking tournament-id tx-sender) ERR_NOT_ELIGIBLE))
      (prize-amount (get prize-amount ranking))
    )
    ;; Validations
    (asserts! (is-eq (get status tournament) STATUS_FINALIZED) ERR_TOURNAMENT_NOT_FINALIZED)
    (asserts! (not (get claimed ranking)) ERR_PRIZE_ALREADY_CLAIMED)
    (asserts! (> prize-amount u0) ERR_NOT_ELIGIBLE)
    
    ;; Mark as claimed
    (map-set tournament-rankings
      { tournament-id: tournament-id, participant: tx-sender }
      (merge ranking { claimed: true })
    )
    
    ;; Transfer prize
    (try! (as-contract (stx-transfer? prize-amount tx-sender tx-sender)))
    
    (ok prize-amount)
  )
)

;; ========================================
;; PUBLIC FUNCTIONS - ADMIN
;; ========================================

(define-public (cancel-tournament (tournament-id uint))
  (let
    (
      (tournament (unwrap! (get-tournament tournament-id) ERR_TOURNAMENT_NOT_FOUND))
    )
    ;; Only organizer can cancel
    (asserts! (is-eq tx-sender (get organizer tournament)) ERR_UNAUTHORIZED)
    ;; Can only cancel if not finalized
    (asserts! (not (is-eq (get status tournament) STATUS_FINALIZED)) ERR_ALREADY_FINALIZED)
    
    ;; Update status
    (map-set tournaments
      { tournament-id: tournament-id }
      (merge tournament { status: STATUS_CANCELLED })
    )
    
    ;; Note: Refund logic would need to iterate participants
    ;; In production, this would trigger a refund process
    
    (ok true)
  )
)

(define-public (update-platform-treasury (new-treasury principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set platform-treasury new-treasury)
    (ok true)
  )
)

(define-public (toggle-platform-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set platform-paused (not (var-get platform-paused)))
    (ok (var-get platform-paused))
  )
)

;; ========================================
;; INITIALIZATION
;; ========================================

;; Initialize default prize structures for common tournament sizes
(map-set prize-structures { tournament-id: u0, rank: u1 } { percentage-bps: u5000 })
(map-set prize-structures { tournament-id: u0, rank: u2 } { percentage-bps: u3000 })
(map-set prize-structures { tournament-id: u0, rank: u3 } { percentage-bps: u2000 })