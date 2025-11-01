;; camera-on-anxiety-predictor
;; Alerts when you've forgotten to unmute for 5 minutes
;; Tracks mute/unmute patterns and anxiety-inducing meeting moments

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-duration (err u202))
(define-constant err-invalid-timestamp (err u203))
(define-constant err-already-exists (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-invalid-state (err u206))

;; Anxiety thresholds and constants
(define-constant mute-alert-threshold u300) ;; 5 minutes in seconds
(define-constant anxiety-level-low u25)
(define-constant anxiety-level-medium u50)
(define-constant anxiety-level-high u75)
(define-constant max-anxiety-score u100)
(define-constant talking-while-muted-penalty u20)
(define-constant camera-off-penalty u15)
(define-constant late-join-penalty u10)

;; Data Variables
(define-data-var total-incidents-tracked uint u0)
(define-data-var total-users-tracked uint u0)
(define-data-var global-anxiety-average uint u0)

;; Data Maps

;; Track individual meeting sessions
(define-map meeting-sessions
  { session-id: uint }
  {
    participant: principal,
    start-time: uint,
    end-time: uint,
    mute-duration: uint,
    unmute-duration: uint,
    mute-count: uint,
    unmute-count: uint,
    camera-off-duration: uint,
    anxiety-score: uint,
    incidents: uint
  }
)

;; Track anxiety incidents (forgot to unmute, etc.)
(define-map anxiety-incidents
  { incident-id: uint }
  {
    participant: principal,
    session-id: uint,
    incident-type: (string-ascii 50),
    timestamp: uint,
    duration: uint,
    anxiety-impact: uint
  }
)

;; User anxiety statistics
(define-map user-anxiety-stats
  { participant: principal }
  {
    total-sessions: uint,
    total-incidents: uint,
    total-muted-time: uint,
    total-talking-while-muted: uint,
    average-anxiety-score: uint,
    highest-anxiety-score: uint,
    last-session-time: uint,
    total-anxiety-points: uint
  }
)

;; Current mute state tracking
(define-map mute-state
  { participant: principal }
  {
    is-muted: bool,
    mute-start-time: uint,
    last-unmute-time: uint,
    current-session-id: uint
  }
)

;; Alert tracking
(define-map active-alerts
  { alert-id: uint }
  {
    participant: principal,
    alert-type: (string-ascii 50),
    triggered-at: uint,
    is-resolved: bool,
    resolution-time: uint
  }
)

;; Read-only functions

;; Get meeting session details
(define-read-only (get-session (session-id uint))
  (map-get? meeting-sessions { session-id: session-id })
)

;; Get anxiety incident details
(define-read-only (get-incident (incident-id uint))
  (map-get? anxiety-incidents { incident-id: incident-id })
)

;; Get user anxiety statistics
(define-read-only (get-user-stats (participant principal))
  (map-get? user-anxiety-stats { participant: participant })
)

;; Get current mute state
(define-read-only (get-mute-state (participant principal))
  (map-get? mute-state { participant: participant })
)

;; Get alert details
(define-read-only (get-alert (alert-id uint))
  (map-get? active-alerts { alert-id: alert-id })
)

;; Check if user should be alerted (muted for too long)
(define-read-only (should-alert-user (participant principal) (current-time uint))
  (match (map-get? mute-state { participant: participant })
    state
      (if (get is-muted state)
        (let ((mute-duration (- current-time (get mute-start-time state))))
          (>= mute-duration mute-alert-threshold)
        )
        false
      )
    false
  )
)

;; Get total incidents tracked
(define-read-only (get-total-incidents)
  (var-get total-incidents-tracked)
)

;; Get global anxiety average
(define-read-only (get-global-anxiety-average)
  (var-get global-anxiety-average)
)

;; Calculate anxiety score based on multiple factors
(define-read-only (calculate-anxiety-score
  (mute-count uint)
  (mute-duration uint)
  (camera-off-duration uint)
  (incidents uint))
  (let
    (
      ;; Frequent mute/unmute toggling (0-30 points)
      (toggle-score (if (> mute-count u10)
        (+ u20 (* (- mute-count u10) u1))
        (* mute-count u2)))
      
      ;; Extended mute duration (0-25 points)
      (mute-score (if (> mute-duration u600)
        u25
        (/ (* mute-duration u25) u600)))
      
      ;; Camera off time (0-20 points)
      (camera-score (if (> camera-off-duration u1800)
        u20
        (/ (* camera-off-duration u20) u1800)))
      
      ;; Incident penalty (0-25 points)
      (incident-score (* incidents u5))
      
      ;; Total score
      (total-score (+ (+ (+ toggle-score mute-score) camera-score) incident-score))
    )
    ;; Cap at max anxiety score
    (if (> total-score max-anxiety-score)
      max-anxiety-score
      total-score
    )
  )
)

;; Get anxiety level description
(define-read-only (get-anxiety-level (score uint))
  (if (<= score anxiety-level-low)
    "Low"
    (if (<= score anxiety-level-medium)
      "Medium"
      (if (<= score anxiety-level-high)
        "High"
        "Critical"
      )
    )
  )
)

;; Public functions

;; Start a new meeting session
(define-public (start-session (start-time uint))
  (let
    (
      (session-id (+ (var-get total-incidents-tracked) u1))
      (participant tx-sender)
    )
    
    ;; Validate
    (asserts! (> start-time u0) err-invalid-timestamp)
    
    ;; Initialize session
    (map-set meeting-sessions
      { session-id: session-id }
      {
        participant: participant,
        start-time: start-time,
        end-time: u0,
        mute-duration: u0,
        unmute-duration: u0,
        mute-count: u0,
        unmute-count: u0,
        camera-off-duration: u0,
        anxiety-score: u0,
        incidents: u0
      }
    )
    
    ;; Initialize mute state
    (map-set mute-state
      { participant: participant }
      {
        is-muted: false,
        mute-start-time: u0,
        last-unmute-time: start-time,
        current-session-id: session-id
      }
    )
    
    (ok session-id)
  )
)

;; Toggle mute state
(define-public (toggle-mute (session-id uint) (timestamp uint) (is-muting bool))
  (let
    (
      (participant tx-sender)
      (session (unwrap! (map-get? meeting-sessions { session-id: session-id }) err-not-found))
      (current-mute-state (unwrap! (map-get? mute-state { participant: participant }) err-not-found))
    )
    
    ;; Validate participant owns this session
    (asserts! (is-eq participant (get participant session)) err-unauthorized)
    
    (if is-muting
      ;; User is muting
      (let
        (
          (unmute-duration (- timestamp (get last-unmute-time current-mute-state)))
        )
        ;; Update session
        (map-set meeting-sessions
          { session-id: session-id }
          (merge session {
            mute-count: (+ (get mute-count session) u1),
            unmute-duration: (+ (get unmute-duration session) unmute-duration)
          })
        )
        
        ;; Update mute state
        (map-set mute-state
          { participant: participant }
          (merge current-mute-state {
            is-muted: true,
            mute-start-time: timestamp
          })
        )
        
        (ok true)
      )
      ;; User is unmuting
      (let
        (
          (mute-duration (- timestamp (get mute-start-time current-mute-state)))
        )
        ;; Update session
        (map-set meeting-sessions
          { session-id: session-id }
          (merge session {
            unmute-count: (+ (get unmute-count session) u1),
            mute-duration: (+ (get mute-duration session) mute-duration)
          })
        )
        
        ;; Update mute state
        (map-set mute-state
          { participant: participant }
          (merge current-mute-state {
            is-muted: false,
            last-unmute-time: timestamp
          })
        )
        
        (ok true)
      )
    )
  )
)

;; Record an anxiety incident (e.g., talking while muted)
(define-public (record-incident
  (session-id uint)
  (incident-type (string-ascii 50))
  (timestamp uint)
  (duration uint))
  (let
    (
      (incident-id (+ (var-get total-incidents-tracked) u1))
      (participant tx-sender)
      (session (unwrap! (map-get? meeting-sessions { session-id: session-id }) err-not-found))
      (current-stats (default-to
        { total-sessions: u0, total-incidents: u0, total-muted-time: u0,
          total-talking-while-muted: u0, average-anxiety-score: u0,
          highest-anxiety-score: u0, last-session-time: u0, total-anxiety-points: u0 }
        (map-get? user-anxiety-stats { participant: participant })))
      (anxiety-impact talking-while-muted-penalty)
    )
    
    ;; Validate
    (asserts! (is-eq participant (get participant session)) err-unauthorized)
    
    ;; Record incident
    (map-set anxiety-incidents
      { incident-id: incident-id }
      {
        participant: participant,
        session-id: session-id,
        incident-type: incident-type,
        timestamp: timestamp,
        duration: duration,
        anxiety-impact: anxiety-impact
      }
    )
    
    ;; Update session incidents
    (map-set meeting-sessions
      { session-id: session-id }
      (merge session {
        incidents: (+ (get incidents session) u1)
      })
    )
    
    ;; Update user stats
    (map-set user-anxiety-stats
      { participant: participant }
      (merge current-stats {
        total-incidents: (+ (get total-incidents current-stats) u1),
        total-talking-while-muted: (+ (get total-talking-while-muted current-stats) duration)
      })
    )
    
    ;; Update global counter
    (var-set total-incidents-tracked incident-id)
    
    (ok incident-id)
  )
)

;; End session and calculate final anxiety score
(define-public (end-session (session-id uint) (end-time uint) (camera-off-duration uint))
  (let
    (
      (participant tx-sender)
      (session (unwrap! (map-get? meeting-sessions { session-id: session-id }) err-not-found))
      (current-stats (default-to
        { total-sessions: u0, total-incidents: u0, total-muted-time: u0,
          total-talking-while-muted: u0, average-anxiety-score: u0,
          highest-anxiety-score: u0, last-session-time: u0, total-anxiety-points: u0 }
        (map-get? user-anxiety-stats { participant: participant })))
    )
    
    ;; Validate
    (asserts! (is-eq participant (get participant session)) err-unauthorized)
    (asserts! (> end-time (get start-time session)) err-invalid-timestamp)
    
    ;; Calculate final anxiety score
    (let
      (
        (anxiety-score (calculate-anxiety-score
          (get mute-count session)
          (get mute-duration session)
          camera-off-duration
          (get incidents session)))
        (new-total-anxiety (+ (get total-anxiety-points current-stats) anxiety-score))
        (new-total-sessions (+ (get total-sessions current-stats) u1))
        (new-average (/ new-total-anxiety new-total-sessions))
        (new-highest (if (> anxiety-score (get highest-anxiety-score current-stats))
          anxiety-score
          (get highest-anxiety-score current-stats)))
      )
      
      ;; Update session
      (map-set meeting-sessions
        { session-id: session-id }
        (merge session {
          end-time: end-time,
          camera-off-duration: camera-off-duration,
          anxiety-score: anxiety-score
        })
      )
      
      ;; Update user stats
      (map-set user-anxiety-stats
        { participant: participant }
        {
          total-sessions: new-total-sessions,
          total-incidents: (get total-incidents current-stats),
          total-muted-time: (+ (get total-muted-time current-stats) (get mute-duration session)),
          total-talking-while-muted: (get total-talking-while-muted current-stats),
          average-anxiety-score: new-average,
          highest-anxiety-score: new-highest,
          last-session-time: end-time,
          total-anxiety-points: new-total-anxiety
        }
      )
      
      (ok anxiety-score)
    )
  )
)

;; Create an alert for prolonged mute
(define-public (create-alert (alert-type (string-ascii 50)) (timestamp uint))
  (let
    (
      (alert-id (+ (var-get total-incidents-tracked) u1))
      (participant tx-sender)
    )
    
    (map-set active-alerts
      { alert-id: alert-id }
      {
        participant: participant,
        alert-type: alert-type,
        triggered-at: timestamp,
        is-resolved: false,
        resolution-time: u0
      }
    )
    
    (ok alert-id)
  )
)

;; Resolve an active alert
(define-public (resolve-alert (alert-id uint) (resolution-time uint))
  (let
    (
      (participant tx-sender)
      (alert (unwrap! (map-get? active-alerts { alert-id: alert-id }) err-not-found))
    )
    
    (asserts! (is-eq participant (get participant alert)) err-unauthorized)
    (asserts! (not (get is-resolved alert)) err-invalid-state)
    
    (map-set active-alerts
      { alert-id: alert-id }
      (merge alert {
        is-resolved: true,
        resolution-time: resolution-time
      })
    )
    
    (ok true)
  )
)

