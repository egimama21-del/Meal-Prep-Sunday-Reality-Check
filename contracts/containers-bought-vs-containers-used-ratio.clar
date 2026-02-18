;; title: containers-bought-vs-containers-used-ratio
;; version: 1.0.0
;; summary: Tracks the Pinterest-to-DoorDash conversion rate
;; description: This contract monitors meal prep container purchases vs actual usage,
;;              calculating conversion ratios to measure meal prep commitment levels.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-quantity (err u101))
(define-constant err-invalid-date (err u102))
(define-constant err-no-record-found (err u103))
(define-constant err-insufficient-containers (err u104))
(define-constant err-unauthorized (err u105))

;; Multiplier for percentage calculations (avoiding decimals)
(define-constant percentage-multiplier u10000)

;; data vars
(define-data-var total-containers-bought uint u0)
(define-data-var total-containers-used uint u0)
(define-data-var total-users uint u0)
(define-data-var global-conversion-rate uint u0)

;; data maps
;; User purchase records: principal -> {bought, used, last-purchase-date, last-usage-date}
(define-map user-container-stats
  principal
  {
    containers-bought: uint,
    containers-used: uint,
    last-purchase-date: uint,
    last-usage-date: uint,
    total-weeks-tracked: uint,
    best-weekly-ratio: uint,
    worst-weekly-ratio: uint
  }
)

;; Weekly tracking: {user, week-id} -> {bought, used, ratio}
(define-map weekly-stats
  {user: principal, week-id: uint}
  {
    bought: uint,
    used: uint,
    ratio: uint,
    week-start: uint
  }
)

;; Purchase history: {user, purchase-id} -> {quantity, date, fulfilled}
(define-map purchase-records
  {user: principal, purchase-id: uint}
  {quantity: uint, date: uint, containers-remaining: uint}
)

;; Track number of purchases per user
(define-map user-purchase-count principal uint)

;; Achievement badges
(define-map user-achievements
  principal
  {
    perfect-weeks: uint,
    total-badges: uint,
    streak-count: uint,
    max-streak: uint
  }
)

;; public functions

;; Record a container purchase
(define-public (record-container-purchase (quantity uint) (purchase-date uint))
  (let
    (
      (caller tx-sender)
      (current-stats (default-to 
        {containers-bought: u0, containers-used: u0, last-purchase-date: u0, 
         last-usage-date: u0, total-weeks-tracked: u0, best-weekly-ratio: u0, 
         worst-weekly-ratio: percentage-multiplier}
        (map-get? user-container-stats caller)))
      (purchase-count (default-to u0 (map-get? user-purchase-count caller)))
      (new-purchase-id (+ purchase-count u1))
    )
    
    ;; Validate inputs
    (asserts! (> quantity u0) err-invalid-quantity)
    (asserts! (> purchase-date u0) err-invalid-date)
    
    ;; Update user stats
    (map-set user-container-stats
      caller
      (merge current-stats {
        containers-bought: (+ (get containers-bought current-stats) quantity),
        last-purchase-date: purchase-date
      })
    )
    
    ;; Store purchase record
    (map-set purchase-records
      {user: caller, purchase-id: new-purchase-id}
      {quantity: quantity, date: purchase-date, containers-remaining: quantity}
    )
    
    ;; Update purchase count
    (map-set user-purchase-count caller new-purchase-id)
    
    ;; Update global stats
    (var-set total-containers-bought (+ (var-get total-containers-bought) quantity))
    
    ;; Increment user count if first purchase
    (if (is-eq purchase-count u0)
      (var-set total-users (+ (var-get total-users) u1))
      true
    )
    
    (ok {purchase-id: new-purchase-id, quantity: quantity, date: purchase-date})
  )
)

;; Log container usage
(define-public (log-container-usage (quantity uint) (usage-date uint))
  (let
    (
      (caller tx-sender)
      (current-stats (unwrap! (map-get? user-container-stats caller) err-no-record-found))
      (new-used (+ (get containers-used current-stats) quantity))
      (total-bought (get containers-bought current-stats))
    )
    
    ;; Validate inputs
    (asserts! (> quantity u0) err-invalid-quantity)
    (asserts! (> usage-date u0) err-invalid-date)
    (asserts! (<= new-used total-bought) err-insufficient-containers)
    
    ;; Update user stats
    (map-set user-container-stats
      caller
      (merge current-stats {
        containers-used: new-used,
        last-usage-date: usage-date
      })
    )
    
    ;; Update global stats
    (var-set total-containers-used (+ (var-get total-containers-used) quantity))
    
    ;; Calculate and update conversion rate
    (try! (update-user-conversion-rate caller))
    
    (ok {used: new-used, total: total-bought, usage-date: usage-date})
  )
)

;; Record weekly statistics
(define-public (record-weekly-stats (week-id uint) (bought uint) (used uint) (week-start uint))
  (let
    (
      (caller tx-sender)
      (ratio (if (> bought u0)
        (/ (* used percentage-multiplier) bought)
        u0))
      (current-stats (unwrap! (map-get? user-container-stats caller) err-no-record-found))
      (best-ratio (get best-weekly-ratio current-stats))
      (worst-ratio (get worst-weekly-ratio current-stats))
    )
    
    ;; Store weekly stats
    (map-set weekly-stats
      {user: caller, week-id: week-id}
      {bought: bought, used: used, ratio: ratio, week-start: week-start}
    )
    
    ;; Update best/worst ratios
    (map-set user-container-stats
      caller
      (merge current-stats {
        total-weeks-tracked: (+ (get total-weeks-tracked current-stats) u1),
        best-weekly-ratio: (if (> ratio best-ratio) ratio best-ratio),
        worst-weekly-ratio: (if (and (> used u0) (< ratio worst-ratio)) ratio worst-ratio)
      })
    )
    
    ;; Award achievement if perfect week (100% usage)
    (if (is-eq ratio percentage-multiplier)
      (begin
        (unwrap-panic (award-perfect-week caller))
        true
      )
      true
    )
    
    (ok {week-id: week-id, ratio: ratio})
  )
)

;; Award perfect week achievement
(define-public (award-perfect-week (user principal))
  (let
    (
      (current-achievements (default-to
        {perfect-weeks: u0, total-badges: u0, streak-count: u0, max-streak: u0}
        (map-get? user-achievements user)))
      (new-perfect-weeks (+ (get perfect-weeks current-achievements) u1))
      (new-streak (+ (get streak-count current-achievements) u1))
      (current-max-streak (get max-streak current-achievements))
    )
    
    (map-set user-achievements
      user
      {
        perfect-weeks: new-perfect-weeks,
        total-badges: (+ (get total-badges current-achievements) u1),
        streak-count: new-streak,
        max-streak: (if (> new-streak current-max-streak) new-streak current-max-streak)
      }
    )
    
    (ok new-perfect-weeks)
  )
)

;; Reset user streak (call when week is not perfect)
(define-public (reset-streak)
  (let
    (
      (caller tx-sender)
      (current-achievements (default-to
        {perfect-weeks: u0, total-badges: u0, streak-count: u0, max-streak: u0}
        (map-get? user-achievements caller)))
    )
    
    (map-set user-achievements
      caller
      (merge current-achievements {streak-count: u0})
    )
    
    (ok true)
  )
)

;; read only functions

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-container-stats user))
)

;; Get user conversion rate
(define-read-only (get-user-conversion-rate (user principal))
  (match (map-get? user-container-stats user)
    stats
      (let
        (
          (bought (get containers-bought stats))
          (used (get containers-used stats))
        )
        (ok (if (> bought u0)
          (/ (* used percentage-multiplier) bought)
          u0))
      )
    (ok u0)
  )
)

;; Get weekly statistics
(define-read-only (get-weekly-stats (user principal) (week-id uint))
  (ok (map-get? weekly-stats {user: user, week-id: week-id}))
)

;; Get global statistics
(define-read-only (get-global-stats)
  (ok {
    total-bought: (var-get total-containers-bought),
    total-used: (var-get total-containers-used),
    total-users: (var-get total-users),
    global-rate: (var-get global-conversion-rate)
  })
)

;; Get user achievements
(define-read-only (get-user-achievements (user principal))
  (ok (map-get? user-achievements user))
)

;; Get purchase record
(define-read-only (get-purchase-record (user principal) (purchase-id uint))
  (ok (map-get? purchase-records {user: user, purchase-id: purchase-id}))
)

;; Get total purchases for user
(define-read-only (get-user-purchase-count (user principal))
  (ok (default-to u0 (map-get? user-purchase-count user)))
)

;; Calculate global conversion rate
(define-read-only (calculate-global-conversion-rate)
  (let
    (
      (total-bought (var-get total-containers-bought))
      (total-used (var-get total-containers-used))
    )
    (ok (if (> total-bought u0)
      (/ (* total-used percentage-multiplier) total-bought)
      u0))
  )
)

;; private functions

;; Update user conversion rate
(define-private (update-user-conversion-rate (user principal))
  (match (map-get? user-container-stats user)
    stats
      (let
        (
          (bought (get containers-bought stats))
          (used (get containers-used stats))
          (rate (if (> bought u0)
            (/ (* used percentage-multiplier) bought)
            u0))
        )
        ;; Update global conversion rate
        (let
          (
            (total-bought (var-get total-containers-bought))
            (total-used (var-get total-containers-used))
            (global-rate (if (> total-bought u0)
              (/ (* total-used percentage-multiplier) total-bought)
              u0))
          )
          (var-set global-conversion-rate global-rate)
          (ok rate)
        )
      )
    err-no-record-found
  )
)
