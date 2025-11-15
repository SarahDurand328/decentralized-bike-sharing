;; Bike Fleet Manager Contract
;; Manages community bike inventory, maintenance, user access, and cycling advocacy

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-bike-unavailable (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-user-not-registered (err u106))
(define-constant err-active-session (err u107))

;; Bike status types
(define-constant status-available u1)
(define-constant status-in-use u2)
(define-constant status-maintenance u3)
(define-constant status-retired u4)

;; Data Variables
(define-data-var bike-counter uint u0)
(define-data-var user-counter uint u0)
(define-data-var session-counter uint u0)
(define-data-var maintenance-counter uint u0)

;; Data Maps

;; Bike registry with detailed tracking
(define-map bikes
  { bike-id: uint }
  {
    model: (string-ascii 50),
    status: uint,
    location: (string-ascii 100),
    total-rides: uint,
    total-distance: uint,
    last-maintenance: uint,
    maintenance-due: uint,
    registered-at: uint
  }
)

;; User registry
(define-map users
  { user-address: principal }
  {
    user-id: uint,
    registered-at: uint,
    total-rides: uint,
    is-active: bool,
    reputation-score: uint
  }
)

;; Active riding sessions
(define-map sessions
  { session-id: uint }
  {
    bike-id: uint,
    user: principal,
    start-time: uint,
    start-location: (string-ascii 100),
    is-active: bool
  }
)

;; Maintenance records
(define-map maintenance-records
  { maintenance-id: uint }
  {
    bike-id: uint,
    maintenance-type: (string-ascii 50),
    description: (string-ascii 200),
    reported-by: principal,
    completed: bool,
    completed-at: uint,
    priority: uint
  }
)

;; Infrastructure feedback for cycling advocacy
(define-map infrastructure-reports
  { report-id: uint }
  {
    location: (string-ascii 100),
    issue-type: (string-ascii 50),
    description: (string-ascii 200),
    reported-by: principal,
    timestamp: uint,
    upvotes: uint
  }
)

;; Read-only functions

(define-read-only (get-bike (bike-id uint))
  (map-get? bikes { bike-id: bike-id })
)

(define-read-only (get-user (user-address principal))
  (map-get? users { user-address: user-address })
)

(define-read-only (get-session (session-id uint))
  (map-get? sessions { session-id: session-id })
)

(define-read-only (get-maintenance-record (maintenance-id uint))
  (map-get? maintenance-records { maintenance-id: maintenance-id })
)

(define-read-only (get-bike-count)
  (ok (var-get bike-counter))
)

(define-read-only (get-user-count)
  (ok (var-get user-counter))
)

(define-read-only (is-bike-available (bike-id uint))
  (match (map-get? bikes { bike-id: bike-id })
    bike (ok (is-eq (get status bike) status-available))
    (ok false)
  )
)

;; Public functions

;; Register a new bike in the fleet
(define-public (register-bike (model (string-ascii 50)) (location (string-ascii 100)))
  (let
    (
      (new-bike-id (+ (var-get bike-counter) u1))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set bikes
      { bike-id: new-bike-id }
      {
        model: model,
        status: status-available,
        location: location,
        total-rides: u0,
        total-distance: u0,
        last-maintenance: stacks-block-height,
        maintenance-due: (+ stacks-block-height u1000),
        registered-at: stacks-block-height
      }
    )
    (var-set bike-counter new-bike-id)
    (ok new-bike-id)
  )
)

;; Register a new user
(define-public (register-user)
  (let
    (
      (new-user-id (+ (var-get user-counter) u1))
    )
    (asserts! (is-none (map-get? users { user-address: tx-sender })) err-already-exists)
    (map-set users
      { user-address: tx-sender }
      {
        user-id: new-user-id,
        registered-at: stacks-block-height,
        total-rides: u0,
        is-active: true,
        reputation-score: u100
      }
    )
    (var-set user-counter new-user-id)
    (ok new-user-id)
  )
)

;; Start a riding session
(define-public (start-ride (bike-id uint) (start-location (string-ascii 100)))
  (let
    (
      (bike (unwrap! (map-get? bikes { bike-id: bike-id }) err-not-found))
      (user (unwrap! (map-get? users { user-address: tx-sender }) err-user-not-registered))
      (new-session-id (+ (var-get session-counter) u1))
    )
    (asserts! (get is-active user) err-unauthorized)
    (asserts! (is-eq (get status bike) status-available) err-bike-unavailable)
    
    ;; Update bike status
    (map-set bikes
      { bike-id: bike-id }
      (merge bike { status: status-in-use, location: start-location })
    )
    
    ;; Create session
    (map-set sessions
      { session-id: new-session-id }
      {
        bike-id: bike-id,
        user: tx-sender,
        start-time: stacks-block-height,
        start-location: start-location,
        is-active: true
      }
    )
    
    (var-set session-counter new-session-id)
    (ok new-session-id)
  )
)

;; End a riding session
(define-public (end-ride (session-id uint) (end-location (string-ascii 100)) (distance uint))
  (let
    (
      (session (unwrap! (map-get? sessions { session-id: session-id }) err-not-found))
      (bike (unwrap! (map-get? bikes { bike-id: (get bike-id session) }) err-not-found))
      (user (unwrap! (map-get? users { user-address: tx-sender }) err-user-not-registered))
    )
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (asserts! (get is-active session) err-invalid-status)
    
    ;; Update bike
    (map-set bikes
      { bike-id: (get bike-id session) }
      (merge bike {
        status: status-available,
        location: end-location,
        total-rides: (+ (get total-rides bike) u1),
        total-distance: (+ (get total-distance bike) distance)
      })
    )
    
    ;; Update session
    (map-set sessions
      { session-id: session-id }
      (merge session { is-active: false })
    )
    
    ;; Update user stats
    (map-set users
      { user-address: tx-sender }
      (merge user {
        total-rides: (+ (get total-rides user) u1),
        reputation-score: (+ (get reputation-score user) u5)
      })
    )
    
    (ok true)
  )
)

;; Report maintenance issue
(define-public (report-maintenance (bike-id uint) (maintenance-type (string-ascii 50)) 
                                   (description (string-ascii 200)) (priority uint))
  (let
    (
      (bike (unwrap! (map-get? bikes { bike-id: bike-id }) err-not-found))
      (new-maintenance-id (+ (var-get maintenance-counter) u1))
    )
    (asserts! (is-some (map-get? users { user-address: tx-sender })) err-user-not-registered)
    
    ;; Create maintenance record
    (map-set maintenance-records
      { maintenance-id: new-maintenance-id }
      {
        bike-id: bike-id,
        maintenance-type: maintenance-type,
        description: description,
        reported-by: tx-sender,
        completed: false,
        completed-at: u0,
        priority: priority
      }
    )
    
    ;; Update bike status if high priority
    (if (>= priority u3)
      (map-set bikes
        { bike-id: bike-id }
        (merge bike { status: status-maintenance })
      )
      true
    )
    
    (var-set maintenance-counter new-maintenance-id)
    (ok new-maintenance-id)
  )
)

;; Complete maintenance
(define-public (complete-maintenance (maintenance-id uint))
  (let
    (
      (record (unwrap! (map-get? maintenance-records { maintenance-id: maintenance-id }) err-not-found))
      (bike (unwrap! (map-get? bikes { bike-id: (get bike-id record) }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Update maintenance record
    (map-set maintenance-records
      { maintenance-id: maintenance-id }
      (merge record {
        completed: true,
        completed-at: stacks-block-height
      })
    )
    
    ;; Update bike
    (map-set bikes
      { bike-id: (get bike-id record) }
      (merge bike {
        status: status-available,
        last-maintenance: stacks-block-height,
        maintenance-due: (+ stacks-block-height u1000)
      })
    )
    
    (ok true)
  )
)

;; Update bike status
(define-public (update-bike-status (bike-id uint) (new-status uint))
  (let
    (
      (bike (unwrap! (map-get? bikes { bike-id: bike-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-status status-retired) err-invalid-status)
    
    (map-set bikes
      { bike-id: bike-id }
      (merge bike { status: new-status })
    )
    (ok true)
  )
)

;; Report infrastructure issue for cycling advocacy
(define-public (report-infrastructure (location (string-ascii 100)) (issue-type (string-ascii 50))
                                      (description (string-ascii 200)))
  (let
    (
      (report-id (+ (var-get maintenance-counter) u1))
    )
    (asserts! (is-some (map-get? users { user-address: tx-sender })) err-user-not-registered)
    
    (map-set infrastructure-reports
      { report-id: report-id }
      {
        location: location,
        issue-type: issue-type,
        description: description,
        reported-by: tx-sender,
        timestamp: stacks-block-height,
        upvotes: u0
      }
    )
    
    (ok report-id)
  )
)

