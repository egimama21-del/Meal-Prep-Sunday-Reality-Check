;; title: wilted-vegetables-guilt-quantifier
;; version: 1.0.0
;; summary: Calculates emotional cost of forgotten produce drawer contents
;; description: This contract tracks vegetable purchases vs usage, calculating
;;              waste in dollars and guilt points, with achievement tracking.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-amount (err u201))
(define-constant err-invalid-date (err u202))
(define-constant err-invalid-expiry (err u203))
(define-constant err-no-record-found (err u204))
(define-constant err-already-processed (err u205))
(define-constant err-not-expired (err u206))
(define-constant err-invalid-name (err u207))

;; Guilt multiplier constants
(define-constant base-guilt-multiplier u10)
(define-constant time-penalty-per-day u5)
(define-constant redemption-bonus u50)
(define-constant guilt-free-week-threshold u0)

;; Max string length for produce names
(define-constant max-produce-name-length u50)

;; data vars
(define-data-var total-produce-purchased uint u0)
(define-data-var total-produce-used uint u0)
(define-data-var total-waste-dollars uint u0)
(define-data-var total-guilt-points uint u0)
(define-data-var total-users uint u0)

;; data maps

;; User guilt statistics
(define-map user-guilt-stats
  principal
  {
    total-purchased: uint,
    total-used: uint,
    total-wasted: uint,
    waste-dollars: uint,
    guilt-points: uint,
    guilt-free-weeks: uint,
    current-week-guilt: uint,
    last-update: uint
  }
)

;; Individual produce records: {user, produce-id} -> produce details
(define-map produce-records
  {user: principal, produce-id: uint}
  {
    name: (string-ascii 50),
    cost: uint,
    purchase-date: uint,
    expiry-date: uint,
    used: bool,
    usage-date: uint,
    wasted: bool,
    guilt-calculated: bool
  }
)

;; Track number of produce items per user
(define-map user-produce-count principal uint)

;; Weekly guilt tracking: {user, week-id} -> guilt data
(define-map weekly-guilt
  {user: principal, week-id: uint}
  {
    items-purchased: uint,
    items-used: uint,
    items-wasted: uint,
    week-guilt-points: uint,
    week-waste-dollars: uint,
    is-guilt-free: bool
  }
)

;; Monthly guilt summary
(define-map monthly-guilt
  {user: principal, month-id: uint}
  {
    total-guilt: uint,
    total-waste: uint,
    guilt-free-weeks: uint,
    worst-week-guilt: uint
  }
)

;; Redemption tracking
(define-map user-redemptions
  principal
  {
    total-redemptions: uint,
    current-streak: uint,
    best-streak: uint,
    last-redemption-date: uint
  }
)

;; Achievement badges for guilt management
(define-map guilt-achievements
  principal
  {
    perfectionist-badge: bool,
    guilt-warrior-badge: bool,
    redemption-master-badge: bool,
    zero-waste-weeks: uint
  }
)

;; public functions

;; Record a produce purchase
(define-public (record-produce-purchase 
    (name (string-ascii 50)) 
    (cost uint) 
    (purchase-date uint) 
    (expiry-date uint))
  (let
    (
      (caller tx-sender)
      (current-stats (default-to
        {total-purchased: u0, total-used: u0, total-wasted: u0, 
         waste-dollars: u0, guilt-points: u0, guilt-free-weeks: u0, 
         current-week-guilt: u0, last-update: u0}
        (map-get? user-guilt-stats caller)))
      (produce-count (default-to u0 (map-get? user-produce-count caller)))
      (new-produce-id (+ produce-count u1))
    )
    
    ;; Validate inputs
    (asserts! (> (len name) u0) err-invalid-name)
    (asserts! (> cost u0) err-invalid-amount)
    (asserts! (> purchase-date u0) err-invalid-date)
    (asserts! (> expiry-date purchase-date) err-invalid-expiry)
    
    ;; Update user stats
    (map-set user-guilt-stats
      caller
      (merge current-stats {
        total-purchased: (+ (get total-purchased current-stats) u1),
        last-update: purchase-date
      })
    )
    
    ;; Store produce record
    (map-set produce-records
      {user: caller, produce-id: new-produce-id}
      {
        name: name,
        cost: cost,
        purchase-date: purchase-date,
        expiry-date: expiry-date,
        used: false,
        usage-date: u0,
        wasted: false,
        guilt-calculated: false
      }
    )
    
    ;; Update produce count
    (map-set user-produce-count caller new-produce-id)
    
    ;; Update global stats
    (var-set total-produce-purchased (+ (var-get total-produce-purchased) u1))
    
    ;; Increment user count if first purchase
    (if (is-eq produce-count u0)
      (var-set total-users (+ (var-get total-users) u1))
      true
    )
    
    (ok {produce-id: new-produce-id, name: name, cost: cost, expiry: expiry-date})
  )
)

;; Log produce usage (successfully used before expiry)
(define-public (log-produce-usage (produce-id uint) (usage-date uint))
  (let
    (
      (caller tx-sender)
      (produce-record (unwrap! (map-get? produce-records {user: caller, produce-id: produce-id}) err-no-record-found))
      (current-stats (unwrap! (map-get? user-guilt-stats caller) err-no-record-found))
    )
    
    ;; Validate
    (asserts! (not (get used produce-record)) err-already-processed)
    (asserts! (not (get wasted produce-record)) err-already-processed)
    (asserts! (> usage-date u0) err-invalid-date)
    (asserts! (<= usage-date (get expiry-date produce-record)) err-invalid-date)
    
    ;; Mark as used
    (map-set produce-records
      {user: caller, produce-id: produce-id}
      (merge produce-record {used: true, usage-date: usage-date})
    )
    
    ;; Update user stats
    (map-set user-guilt-stats
      caller
      (merge current-stats {
        total-used: (+ (get total-used current-stats) u1),
        last-update: usage-date
      })
    )
    
    ;; Update global stats
    (var-set total-produce-used (+ (var-get total-produce-used) u1))
    
    ;; Award redemption if recovering from guilt
    (if (> (get current-week-guilt current-stats) u0)
      (begin
        (unwrap-panic (award-redemption caller usage-date))
        true
      )
      true
    )
    
    (ok {produce-id: produce-id, status: "used", usage-date: usage-date})
  )
)

;; Calculate guilt for wasted produce (called after expiry)
(define-public (calculate-waste-guilt (produce-id uint) (current-date uint))
  (let
    (
      (caller tx-sender)
      (produce-record (unwrap! (map-get? produce-records {user: caller, produce-id: produce-id}) err-no-record-found))
      (current-stats (unwrap! (map-get? user-guilt-stats caller) err-no-record-found))
      (expiry-date (get expiry-date produce-record))
      (cost (get cost produce-record))
      (days-wasted (if (> current-date expiry-date) (- current-date expiry-date) u0))
      (guilt-points (+ (* cost base-guilt-multiplier) (* days-wasted time-penalty-per-day)))
    )
    
    ;; Validate
    (asserts! (not (get used produce-record)) err-already-processed)
    (asserts! (not (get guilt-calculated produce-record)) err-already-processed)
    (asserts! (>= current-date expiry-date) err-not-expired)
    
    ;; Mark as wasted and guilt calculated
    (map-set produce-records
      {user: caller, produce-id: produce-id}
      (merge produce-record {wasted: true, guilt-calculated: true})
    )
    
    ;; Update user stats
    (map-set user-guilt-stats
      caller
      (merge current-stats {
        total-wasted: (+ (get total-wasted current-stats) u1),
        waste-dollars: (+ (get waste-dollars current-stats) cost),
        guilt-points: (+ (get guilt-points current-stats) guilt-points),
        current-week-guilt: (+ (get current-week-guilt current-stats) guilt-points),
        last-update: current-date
      })
    )
    
    ;; Update global stats
    (var-set total-waste-dollars (+ (var-get total-waste-dollars) cost))
    (var-set total-guilt-points (+ (var-get total-guilt-points) guilt-points))
    
    (ok {produce-id: produce-id, guilt-points: guilt-points, waste-cost: cost})
  )
)

;; Record weekly guilt summary
(define-public (record-weekly-guilt (week-id uint) (items-purchased uint) 
    (items-used uint) (items-wasted uint) (week-guilt uint) (week-waste uint))
  (let
    (
      (caller tx-sender)
      (is-guilt-free (is-eq week-guilt u0))
      (current-stats (unwrap! (map-get? user-guilt-stats caller) err-no-record-found))
    )
    
    ;; Store weekly stats
    (map-set weekly-guilt
      {user: caller, week-id: week-id}
      {
        items-purchased: items-purchased,
        items-used: items-used,
        items-wasted: items-wasted,
        week-guilt-points: week-guilt,
        week-waste-dollars: week-waste,
        is-guilt-free: is-guilt-free
      }
    )
    
    ;; Update guilt-free weeks counter
    (begin
      (if is-guilt-free
        (begin
          (map-set user-guilt-stats
            caller
            (merge current-stats {
              guilt-free-weeks: (+ (get guilt-free-weeks current-stats) u1),
              current-week-guilt: u0
            })
          )
          ;; Award achievement for guilt-free week
          (unwrap-panic (award-guilt-free-week caller))
          true
        )
        ;; Reset current week guilt for next week
        (begin
          (map-set user-guilt-stats
            caller
            (merge current-stats {current-week-guilt: u0})
          )
          true
        )
      )
    )
    
    (ok {week-id: week-id, guilt-free: is-guilt-free})
  )
)

;; Award redemption for successful produce usage
(define-public (award-redemption (user principal) (redemption-date uint))
  (let
    (
      (current-redemptions (default-to
        {total-redemptions: u0, current-streak: u0, best-streak: u0, last-redemption-date: u0}
        (map-get? user-redemptions user)))
      (new-streak (+ (get current-streak current-redemptions) u1))
      (best-streak (get best-streak current-redemptions))
    )
    
    (map-set user-redemptions
      user
      {
        total-redemptions: (+ (get total-redemptions current-redemptions) u1),
        current-streak: new-streak,
        best-streak: (if (> new-streak best-streak) new-streak best-streak),
        last-redemption-date: redemption-date
      }
    )
    
    (ok new-streak)
  )
)

;; Award guilt-free week achievement
(define-public (award-guilt-free-week (user principal))
  (let
    (
      (current-achievements (default-to
        {perfectionist-badge: false, guilt-warrior-badge: false, 
         redemption-master-badge: false, zero-waste-weeks: u0}
        (map-get? guilt-achievements user)))
      (new-zero-waste-weeks (+ (get zero-waste-weeks current-achievements) u1))
    )
    
    (map-set guilt-achievements
      user
      (merge current-achievements {
        zero-waste-weeks: new-zero-waste-weeks,
        perfectionist-badge: (>= new-zero-waste-weeks u4)
      })
    )
    
    (ok new-zero-waste-weeks)
  )
)

;; Reset user's redemption streak
(define-public (reset-redemption-streak)
  (let
    (
      (caller tx-sender)
      (current-redemptions (default-to
        {total-redemptions: u0, current-streak: u0, best-streak: u0, last-redemption-date: u0}
        (map-get? user-redemptions caller)))
    )
    
    (map-set user-redemptions
      caller
      (merge current-redemptions {current-streak: u0})
    )
    
    (ok true)
  )
)

;; read only functions

;; Get user guilt score
(define-read-only (get-user-guilt-score (user principal))
  (ok (map-get? user-guilt-stats user))
)

;; Get produce record
(define-read-only (get-produce-record (user principal) (produce-id uint))
  (ok (map-get? produce-records {user: user, produce-id: produce-id}))
)

;; Get user's total produce count
(define-read-only (get-user-produce-count (user principal))
  (ok (default-to u0 (map-get? user-produce-count user)))
)

;; Get weekly guilt stats
(define-read-only (get-weekly-guilt-stats (user principal) (week-id uint))
  (ok (map-get? weekly-guilt {user: user, week-id: week-id}))
)

;; Get monthly guilt summary
(define-read-only (get-monthly-guilt-summary (user principal) (month-id uint))
  (ok (map-get? monthly-guilt {user: user, month-id: month-id}))
)

;; Get user redemptions
(define-read-only (get-user-redemptions (user principal))
  (ok (map-get? user-redemptions user))
)

;; Get user achievements
(define-read-only (get-user-achievements (user principal))
  (ok (map-get? guilt-achievements user))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-purchased: (var-get total-produce-purchased),
    total-used: (var-get total-produce-used),
    total-waste-dollars: (var-get total-waste-dollars),
    total-guilt-points: (var-get total-guilt-points),
    total-users: (var-get total-users)
  })
)

;; Calculate potential guilt for produce (before it expires)
(define-read-only (calculate-potential-guilt (user principal) (produce-id uint) (projected-waste-date uint))
  (match (map-get? produce-records {user: user, produce-id: produce-id})
    produce
      (let
        (
          (cost (get cost produce))
          (expiry-date (get expiry-date produce))
          (days-wasted (if (> projected-waste-date expiry-date) 
            (- projected-waste-date expiry-date) 
            u0))
          (guilt-points (+ (* cost base-guilt-multiplier) (* days-wasted time-penalty-per-day)))
        )
        (ok guilt-points)
      )
    err-no-record-found
  )
)

;; Get user waste percentage
(define-read-only (get-user-waste-percentage (user principal))
  (match (map-get? user-guilt-stats user)
    stats
      (let
        (
          (total (get total-purchased stats))
          (wasted (get total-wasted stats))
        )
        (ok (if (> total u0)
          (/ (* wasted u10000) total)
          u0))
      )
    (ok u0)
  )
)

;; private functions
;; (None needed for this contract)
