;; zoom-fatigue-intensity-meter
;; Measures suffering levels of back-to-back video calls
;; Tracks meeting sequences, calculates fatigue scores, and generates intensity reports

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-duration (err u102))
(define-constant err-invalid-participant (err u103))
(define-constant err-meeting-exists (err u104))
(define-constant err-invalid-fatigue-score (err u105))
(define-constant err-unauthorized (err u106))

;; Maximum values for validation
(define-constant max-meeting-duration u480) ;; 8 hours in minutes
(define-constant max-fatigue-score u100)
(define-constant fatigue-threshold-low u30)
(define-constant fatigue-threshold-medium u60)
(define-constant fatigue-threshold-high u85)

;; Data Variables
(define-data-var total-meetings-tracked uint u0)
(define-data-var total-participants uint u0)
(define-data-var global-fatigue-average uint u0)

;; Data Maps

;; Store meeting information
(define-map meetings
  { meeting-id: uint }
  {
    participant: principal,
    duration: uint,
    start-time: uint,
    end-time: uint,
    is-back-to-back: bool,
    meeting-count-today: uint,
    fatigue-score: uint
  }
)

;; Track participant's total statistics
(define-map participant-stats
  { participant: principal }
  {
    total-meetings: uint,
    total-minutes: uint,
    highest-fatigue-score: uint,
    average-fatigue-score: uint,
    consecutive-meetings: uint,
    last-meeting-time: uint,
    total-fatigue-points: uint
  }
)

;; Daily fatigue tracking
(define-map daily-fatigue
  { participant: principal, day: uint }
  {
    meetings-today: uint,
    minutes-today: uint,
    current-fatigue-score: uint,
    peak-fatigue-score: uint
  }
)

;; Fatigue level classification
(define-map fatigue-levels
  { level: (string-ascii 20) }
  { min-score: uint, max-score: uint, description: (string-ascii 100) }
)

;; Read-only functions

;; Get meeting details by ID
(define-read-only (get-meeting (meeting-id uint))
  (map-get? meetings { meeting-id: meeting-id })
)

;; Get participant statistics
(define-read-only (get-participant-stats (participant principal))
  (map-get? participant-stats { participant: participant })
)

;; Get daily fatigue for a participant
(define-read-only (get-daily-fatigue (participant principal) (day uint))
  (map-get? daily-fatigue { participant: participant, day: day })
)

;; Calculate if meeting is back-to-back (within 15 minutes of last meeting)
(define-read-only (is-back-to-back-meeting (participant principal) (start-time uint))
  (match (map-get? participant-stats { participant: participant })
    stats
      (let ((time-diff (- start-time (get last-meeting-time stats))))
        (<= time-diff u15)
      )
    false
  )
)

;; Get total meetings tracked globally
(define-read-only (get-total-meetings)
  (var-get total-meetings-tracked)
)

;; Get global average fatigue
(define-read-only (get-global-fatigue-average)
  (var-get global-fatigue-average)
)

;; Calculate fatigue score based on multiple factors
(define-read-only (calculate-fatigue-score 
  (duration uint) 
  (is-back-to-back bool) 
  (meetings-today uint)
  (consecutive-meetings uint))
  (let
    (
      ;; Base score from duration (0-40 points)
      (duration-score (/ (* duration u40) max-meeting-duration))
      
      ;; Back-to-back penalty (0-25 points)
      (b2b-penalty (if is-back-to-back u25 u0))
      
      ;; Daily meeting count penalty (0-20 points)
      (daily-penalty (if (>= meetings-today u5) 
        (+ u10 (* (- meetings-today u5) u2)) 
        (* meetings-today u2)))
      
      ;; Consecutive meeting penalty (0-15 points)
      (consecutive-penalty (if (>= consecutive-meetings u3)
        (+ u10 (* (- consecutive-meetings u3) u1))
        (* consecutive-meetings u2)))
      
      ;; Total score
      (total-score (+ (+ (+ duration-score b2b-penalty) daily-penalty) consecutive-penalty))
    )
    ;; Cap at max fatigue score
    (if (> total-score max-fatigue-score)
      max-fatigue-score
      total-score
    )
  )
)

;; Get fatigue level description
(define-read-only (get-fatigue-level (score uint))
  (if (<= score fatigue-threshold-low)
    "Low"
    (if (<= score fatigue-threshold-medium)
      "Medium"
      (if (<= score fatigue-threshold-high)
        "High"
        "Critical"
      )
    )
  )
)

;; Public functions

;; Record a new meeting and calculate fatigue
(define-public (record-meeting 
  (duration uint) 
  (start-time uint) 
  (end-time uint))
  (let
    (
      (meeting-id (+ (var-get total-meetings-tracked) u1))
      (participant tx-sender)
      (day (/ start-time u86400)) ;; Convert timestamp to day number
      (current-stats (default-to 
        { total-meetings: u0, total-minutes: u0, highest-fatigue-score: u0, 
          average-fatigue-score: u0, consecutive-meetings: u0, last-meeting-time: u0,
          total-fatigue-points: u0 }
        (map-get? participant-stats { participant: participant })))
      (daily-stats (default-to
        { meetings-today: u0, minutes-today: u0, current-fatigue-score: u0, peak-fatigue-score: u0 }
        (map-get? daily-fatigue { participant: participant, day: day })))
      (is-b2b (is-back-to-back-meeting participant start-time))
      (new-consecutive (if is-b2b (+ (get consecutive-meetings current-stats) u1) u1))
      (meetings-today (+ (get meetings-today daily-stats) u1))
    )
    
    ;; Validate inputs
    (asserts! (> duration u0) err-invalid-duration)
    (asserts! (<= duration max-meeting-duration) err-invalid-duration)
    (asserts! (< start-time end-time) err-invalid-duration)
    
    ;; Calculate fatigue score
    (let
      (
        (fatigue-score (calculate-fatigue-score duration is-b2b meetings-today new-consecutive))
        (new-total-fatigue (+ (get total-fatigue-points current-stats) fatigue-score))
        (new-total-meetings (+ (get total-meetings current-stats) u1))
        (new-average (/ new-total-fatigue new-total-meetings))
        (new-highest (if (> fatigue-score (get highest-fatigue-score current-stats))
          fatigue-score
          (get highest-fatigue-score current-stats)))
        (new-peak-daily (if (> fatigue-score (get peak-fatigue-score daily-stats))
          fatigue-score
          (get peak-fatigue-score daily-stats)))
      )
      
      ;; Store meeting
      (map-set meetings
        { meeting-id: meeting-id }
        {
          participant: participant,
          duration: duration,
          start-time: start-time,
          end-time: end-time,
          is-back-to-back: is-b2b,
          meeting-count-today: meetings-today,
          fatigue-score: fatigue-score
        }
      )
      
      ;; Update participant stats
      (map-set participant-stats
        { participant: participant }
        {
          total-meetings: new-total-meetings,
          total-minutes: (+ (get total-minutes current-stats) duration),
          highest-fatigue-score: new-highest,
          average-fatigue-score: new-average,
          consecutive-meetings: new-consecutive,
          last-meeting-time: end-time,
          total-fatigue-points: new-total-fatigue
        }
      )
      
      ;; Update daily stats
      (map-set daily-fatigue
        { participant: participant, day: day }
        {
          meetings-today: meetings-today,
          minutes-today: (+ (get minutes-today daily-stats) duration),
          current-fatigue-score: fatigue-score,
          peak-fatigue-score: new-peak-daily
        }
      )
      
      ;; Update global counters
      (var-set total-meetings-tracked meeting-id)
      
      (ok meeting-id)
    )
  )
)

;; Reset daily fatigue for a new day
(define-public (reset-daily-fatigue (participant principal) (day uint))
  (begin
    (asserts! (is-eq tx-sender participant) err-unauthorized)
    (map-delete daily-fatigue { participant: participant, day: day })
    (ok true)
  )
)

;; Administrative function to update global average
(define-public (update-global-average)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; In a real implementation, this would calculate across all participants
    (var-set global-fatigue-average u50)
    (ok true)
  )
)

