;; Hiraeth Fantasy Sports Platform
;; A DeFi-integrated fantasy sports platform with novel economic mechanisms

;; =============================================================================
;; CONSTANTS & ERROR CODES
;; =============================================================================

(define-constant CONTRACT-OWNER tx-sender)
(define-constant PLATFORM-FEE u50) ;; 0.5% fee (basis points)

;; Error codes
(define-constant ERR-UNAUTHORIZED (err u1001))
(define-constant ERR-INVALID-AMOUNT (err u1002))
(define-constant ERR-LEAGUE-NOT-FOUND (err u1003))
(define-constant ERR-LEAGUE-ALREADY-STARTED (err u1004))
(define-constant ERR-LEAGUE-NOT-STARTED (err u1005))
(define-constant ERR-LEAGUE-ENDED (err u1006))
(define-constant ERR-PLAYER-NOT-FOUND (err u1007))
(define-constant ERR-INSUFFICIENT-FUNDS (err u1008))
(define-constant ERR-ALREADY-JOINED (err u1009))
(define-constant ERR-LEAGUE-FULL (err u1010))
(define-constant ERR-INVALID-TEAM-COMPOSITION (err u1011))
(define-constant ERR-PERFORMANCE-ALREADY-UPDATED (err u1012))
(define-constant ERR-INVALID-ORACLE (err u1013))
(define-constant ERR-DISTRIBUTION-FAILED (err u1014))
(define-constant ERR-INVALID-YIELD-RATE (err u1015))

;; =============================================================================
;; DATA STRUCTURES
;; =============================================================================

;; League status enumeration
(define-constant LEAGUE-PENDING u0)
(define-constant LEAGUE-ACTIVE u1)
(define-constant LEAGUE-ENDED u2)

;; Player positions
(define-constant POS-QUARTERBACK u1)
(define-constant POS-RUNNING-BACK u2)
(define-constant POS-WIDE-RECEIVER u3)
(define-constant POS-TIGHT-END u4)
(define-constant POS-DEFENSE u5)
(define-constant POS-KICKER u6)

;; League configuration
(define-map leagues
  { league-id: uint }
  {
    name: (string-ascii 64),
    creator: principal,
    entry-fee: uint,
    max-participants: uint,
    current-participants: uint,
    prize-pool: uint,
    status: uint,
    start-block: uint,
    end-block: uint,
    week: uint,
    yield-earned: uint,
    distributed: bool
  }
)

;; Player registry
(define-map players
  { player-id: uint }
  {
    name: (string-ascii 64),
    team: (string-ascii 32),
    position: uint,
    salary: uint,
    is-active: bool
  }
)

;; User teams within leagues - simplified structure
(define-map user-teams
  { league-id: uint, user: principal }
  {
    team-name: (string-ascii 32),
    qb: uint,
    rb1: uint,
    rb2: uint,
    wr1: uint,
    wr2: uint,
    wr3: uint,
    te: uint,
    def: uint,
    k: uint,
    total-salary: uint,
    performance-score: uint,
    rank: uint,
    rewards-claimed: bool
  }
)

;; League participants
(define-map league-participants
  { league-id: uint, user: principal }
  { joined-at-block: uint, active: bool }
)

;; Oracle authorization
(define-map authorized-oracles
  { oracle: principal }
  { is-authorized: bool, reputation-score: uint }
)

;; Performance tracking per week
(define-map player-weekly-performance
  { player-id: uint, week: uint }
  { 
    points: uint,
    verified: bool,
    oracle: principal,
    block-height: uint
  }
)

;; =============================================================================
;; DATA VARIABLES
;; =============================================================================

(define-data-var next-league-id uint u1)
(define-data-var next-player-id uint u1)
(define-data-var total-value-locked uint u0)
(define-data-var platform-revenue uint u0)
(define-data-var base-yield-rate uint u500) ;; 5% APY in basis points
(define-data-var contract-paused bool false)

;; =============================================================================
;; PRIVATE FUNCTIONS
;; =============================================================================

(define-private (calculate-platform-fee (amount uint))
  (/ (* amount PLATFORM-FEE) u10000)
)

(define-private (calculate-yield (principal-amount uint) (blocks-elapsed uint))
  (let ((annual-yield (/ (* principal-amount (var-get base-yield-rate)) u10000))
        (block-fraction (/ blocks-elapsed u52560))) ;; ~52,560 blocks per year
    (/ (* annual-yield block-fraction) u1)
  )
)

(define-private (is-valid-position (player-id uint) (position uint))
  (match (map-get? players { player-id: player-id })
    player (is-eq (get position player) position)
    false
  )
)

(define-private (get-player-salary (player-id uint))
  (match (map-get? players { player-id: player-id })
    player (get salary player)
    u0
  )
)

(define-private (calculate-team-salary 
  (qb uint) (rb1 uint) (rb2 uint) 
  (wr1 uint) (wr2 uint) (wr3 uint) 
  (te uint) (def uint) (k uint))
  (+ 
    (get-player-salary qb)
    (+ (get-player-salary rb1) (get-player-salary rb2))
    (+ (get-player-salary wr1) (+ (get-player-salary wr2) (get-player-salary wr3)))
    (+ (get-player-salary te) (+ (get-player-salary def) (get-player-salary k)))
  )
)

(define-private (is-valid-team-composition 
  (qb uint) (rb1 uint) (rb2 uint) 
  (wr1 uint) (wr2 uint) (wr3 uint) 
  (te uint) (def uint) (k uint))
  (and 
    (is-valid-position qb POS-QUARTERBACK)
    (is-valid-position rb1 POS-RUNNING-BACK)
    (is-valid-position rb2 POS-RUNNING-BACK)
    (is-valid-position wr1 POS-WIDE-RECEIVER)
    (is-valid-position wr2 POS-WIDE-RECEIVER)
    (is-valid-position wr3 POS-WIDE-RECEIVER)
    (is-valid-position te POS-TIGHT-END)
    (is-valid-position def POS-DEFENSE)
    (is-valid-position k POS-KICKER)
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - LEAGUE MANAGEMENT
;; =============================================================================

(define-public (create-league 
  (name (string-ascii 64))
  (entry-fee uint)
  (max-participants uint)
  (duration-blocks uint))
  (let ((league-id (var-get next-league-id)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (> entry-fee u0) ERR-INVALID-AMOUNT)
    (asserts! (and (>= max-participants u2) (<= max-participants u100)) ERR-INVALID-AMOUNT)
    
    (map-set leagues
      { league-id: league-id }
      {
        name: name,
        creator: tx-sender,
        entry-fee: entry-fee,
        max-participants: max-participants,
        current-participants: u0,
        prize-pool: u0,
        status: LEAGUE-PENDING,
        start-block: (+ stacks-block-height u144), ;; Start in ~1 day
        end-block: (+ stacks-block-height duration-blocks),
        week: u1,
        yield-earned: u0,
        distributed: false
      }
    )
    
    (var-set next-league-id (+ league-id u1))
    (ok league-id)
  )
)

(define-public (join-league 
  (league-id uint) 
  (team-name (string-ascii 32))
  (qb uint) (rb1 uint) (rb2 uint) 
  (wr1 uint) (wr2 uint) (wr3 uint) 
  (te uint) (def uint) (k uint))
  (let (
    (league (unwrap! (map-get? leagues { league-id: league-id }) ERR-LEAGUE-NOT-FOUND))
    (entry-fee (get entry-fee league))
    (team-salary (calculate-team-salary qb rb1 rb2 wr1 wr2 wr3 te def k))
    (platform-fee (calculate-platform-fee entry-fee))
    (prize-contribution (- entry-fee platform-fee))
  )
    ;; Validations
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status league) LEAGUE-PENDING) ERR-LEAGUE-ALREADY-STARTED)
    (asserts! (< (get current-participants league) (get max-participants league)) ERR-LEAGUE-FULL)
    (asserts! (is-none (map-get? league-participants { league-id: league-id, user: tx-sender })) ERR-ALREADY-JOINED)
    (asserts! (is-valid-team-composition qb rb1 rb2 wr1 wr2 wr3 te def k) ERR-INVALID-TEAM-COMPOSITION)
    (asserts! (<= team-salary u60000) ERR-INVALID-AMOUNT) ;; Salary cap
    
    ;; Transfer entry fee
    (try! (stx-transfer? entry-fee tx-sender (as-contract tx-sender)))
    
    ;; Update league
    (map-set leagues
      { league-id: league-id }
      (merge league {
        current-participants: (+ (get current-participants league) u1),
        prize-pool: (+ (get prize-pool league) prize-contribution)
      })
    )
    
    ;; Record participation
    (map-set league-participants
      { league-id: league-id, user: tx-sender }
      { joined-at-block: stacks-block-height, active: true }
    )
    
    ;; Create user team
    (map-set user-teams
      { league-id: league-id, user: tx-sender }
      {
        team-name: team-name,
        qb: qb, rb1: rb1, rb2: rb2,
        wr1: wr1, wr2: wr2, wr3: wr3,
        te: te, def: def, k: k,
        total-salary: team-salary,
        performance-score: u0,
        rank: u0,
        rewards-claimed: false
      }
    )
    
    ;; Update platform stats
    (var-set platform-revenue (+ (var-get platform-revenue) platform-fee))
    (var-set total-value-locked (+ (var-get total-value-locked) entry-fee))
    
    (ok true)
  )
)

(define-public (start-league (league-id uint))
  (let ((league (unwrap! (map-get? leagues { league-id: league-id }) ERR-LEAGUE-NOT-FOUND)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq tx-sender (get creator league)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status league) LEAGUE-PENDING) ERR-LEAGUE-ALREADY-STARTED)
    (asserts! (>= (get current-participants league) u2) ERR-INVALID-AMOUNT)
    
    (map-set leagues
      { league-id: league-id }
      (merge league { status: LEAGUE-ACTIVE })
    )
    
    (ok true)
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - PLAYER MANAGEMENT
;; =============================================================================

(define-public (add-player 
  (name (string-ascii 64))
  (team (string-ascii 32))
  (position uint)
  (salary uint))
  (let ((player-id (var-get next-player-id)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (>= position u1) (<= position u6)) ERR-INVALID-AMOUNT)
    (asserts! (> salary u0) ERR-INVALID-AMOUNT)
    
    (map-set players
      { player-id: player-id }
      {
        name: name,
        team: team,
        position: position,
        salary: salary,
        is-active: true
      }
    )
    
    (var-set next-player-id (+ player-id u1))
    (ok player-id)
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - ORACLE & PERFORMANCE
;; =============================================================================

(define-public (authorize-oracle (oracle principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (map-set authorized-oracles
      { oracle: oracle }
      { is-authorized: true, reputation-score: u100 }
    )
    (ok true)
  )
)

(define-public (update-player-performance (player-id uint) (week uint) (points uint))
  (let ((oracle-data (unwrap! (map-get? authorized-oracles { oracle: tx-sender }) ERR-INVALID-ORACLE)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (get is-authorized oracle-data) ERR-UNAUTHORIZED)
    (asserts! (is-none (map-get? player-weekly-performance { player-id: player-id, week: week })) ERR-PERFORMANCE-ALREADY-UPDATED)
    
    (map-set player-weekly-performance
      { player-id: player-id, week: week }
      {
        points: points,
        verified: true,
        oracle: tx-sender,
        block-height: stacks-block-height
      }
    )
    
    (ok true)
  )
)

(define-public (calculate-team-score (league-id uint) (user principal) (week uint))
  (let (
    (team (unwrap! (map-get? user-teams { league-id: league-id, user: user }) ERR-LEAGUE-NOT-FOUND))
    (qb-score (get-player-week-score (get qb team) week))
    (rb1-score (get-player-week-score (get rb1 team) week))
    (rb2-score (get-player-week-score (get rb2 team) week))
    (wr1-score (get-player-week-score (get wr1 team) week))
    (wr2-score (get-player-week-score (get wr2 team) week))
    (wr3-score (get-player-week-score (get wr3 team) week))
    (te-score (get-player-week-score (get te team) week))
    (def-score (get-player-week-score (get def team) week))
    (k-score (get-player-week-score (get k team) week))
    (total-score (+ qb-score (+ rb1-score (+ rb2-score (+ wr1-score (+ wr2-score (+ wr3-score (+ te-score (+ def-score k-score)))))))))
  )
    (map-set user-teams
      { league-id: league-id, user: user }
      (merge team { performance-score: total-score })
    )
    (ok total-score)
  )
)

(define-private (get-player-week-score (player-id uint) (week uint))
  (match (map-get? player-weekly-performance { player-id: player-id, week: week })
    performance (get points performance)
    u0
  )
)

;; =============================================================================
;; PUBLIC FUNCTIONS - YIELD & REWARDS
;; =============================================================================

(define-public (compound-yield (league-id uint))
  (let (
    (league (unwrap! (map-get? leagues { league-id: league-id }) ERR-LEAGUE-NOT-FOUND))
    (blocks-elapsed (- stacks-block-height (get start-block league)))
    (yield-earned (calculate-yield (get prize-pool league) blocks-elapsed))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status league) LEAGUE-ACTIVE) ERR-LEAGUE-NOT-STARTED)
    
    (map-set leagues
      { league-id: league-id }
      (merge league { yield-earned: yield-earned })
    )
    
    (ok yield-earned)
  )
)

(define-public (end-league-and-distribute (league-id uint))
  (let ((league (unwrap! (map-get? leagues { league-id: league-id }) ERR-LEAGUE-NOT-FOUND)))
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq tx-sender (get creator league)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status league) LEAGUE-ACTIVE) ERR-LEAGUE-NOT-STARTED)
    (asserts! (>= stacks-block-height (get end-block league)) ERR-LEAGUE-NOT-STARTED)
    (asserts! (not (get distributed league)) ERR-DISTRIBUTION-FAILED)
    
    ;; Compound final yield
    (try! (compound-yield league-id))
    
    ;; Mark league as ended and distributed
    (map-set leagues
      { league-id: league-id }
      (merge league { 
        status: LEAGUE-ENDED,
        distributed: true
      })
    )
    
    (ok true)
  )
)

(define-public (claim-rewards (league-id uint))
  (let (
    (league (unwrap! (map-get? leagues { league-id: league-id }) ERR-LEAGUE-NOT-FOUND))
    (team (unwrap! (map-get? user-teams { league-id: league-id, user: tx-sender }) ERR-LEAGUE-NOT-FOUND))
    (base-prize (get prize-pool league))
    (yield-bonus (get yield-earned league))
    (total-pot (+ base-prize yield-bonus))
    (reward-amount (if (is-eq (get rank team) u1)
                    (/ (* total-pot u70) u100) ;; 70% to winner
                    (/ (* total-pot u30) u100)  ;; 30% split among others
                   ))
  )
    (asserts! (not (var-get contract-paused)) ERR-UNAUTHORIZED)
    (asserts! (is-eq (get status league) LEAGUE-ENDED) ERR-LEAGUE-NOT-STARTED)
    (asserts! (get distributed league) ERR-DISTRIBUTION-FAILED)
    (asserts! (not (get rewards-claimed team)) ERR-DISTRIBUTION-FAILED)
    
    ;; Transfer reward
    (try! (as-contract (stx-transfer? reward-amount tx-sender tx-sender)))
    
    ;; Mark as claimed
    (map-set user-teams
      { league-id: league-id, user: tx-sender }
      (merge team { rewards-claimed: true })
    )
    
    (var-set total-value-locked (- (var-get total-value-locked) reward-amount))
    (ok reward-amount)
  )
)

;; =============================================================================
;; READ-ONLY FUNCTIONS
;; =============================================================================

(define-read-only (get-league (league-id uint))
  (map-get? leagues { league-id: league-id })
)

(define-read-only (get-player (player-id uint))
  (map-get? players { player-id: player-id })
)

(define-read-only (get-user-team (league-id uint) (user principal))
  (map-get? user-teams { league-id: league-id, user: user })
)

(define-read-only (get-platform-stats)
  {
    total-value-locked: (var-get total-value-locked),
    platform-revenue: (var-get platform-revenue),
    next-league-id: (var-get next-league-id),
    next-player-id: (var-get next-player-id),
    contract-paused: (var-get contract-paused)
  }
)

(define-read-only (get-player-performance (player-id uint) (week uint))
  (map-get? player-weekly-performance { player-id: player-id, week: week })
)

(define-read-only (is-paused)
  (var-get contract-paused)
)

;; =============================================================================
;; ADMIN FUNCTIONS
;; =============================================================================

(define-public (update-yield-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (and (>= new-rate u100) (<= new-rate u2000)) ERR-INVALID-YIELD-RATE)
    (var-set base-yield-rate new-rate)
    (ok true)
  )
)

(define-public (withdraw-platform-fees)
  (let ((fees (var-get platform-revenue)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (asserts! (> fees u0) ERR-INSUFFICIENT-FUNDS)
    
    (try! (as-contract (stx-transfer? fees tx-sender CONTRACT-OWNER)))
    (var-set platform-revenue u0)
    (ok fees)
  )
)

(define-public (emergency-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (emergency-unpause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (deactivate-player (player-id uint))
  (let ((player (unwrap! (map-get? players { player-id: player-id }) ERR-PLAYER-NOT-FOUND)))
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
    
    (map-set players
      { player-id: player-id }
      (merge player { is-active: false })
    )
    (ok true)
  )
)

;; Contract initialization
(begin
  (var-set next-league-id u1)
  (var-set next-player-id u1)
  (var-set contract-paused false)
)