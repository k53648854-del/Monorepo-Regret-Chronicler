;; title: ci-pipeline-duration-explosion
;; version: 1.0.0
;; summary: Tracks CI/CD pipeline build times documenting the exponential growth in build duration
;; description: This contract monitors and records CI pipeline execution times, providing transparency
;;              into the evolution of build times from 2 minutes to "go get coffee, lunch, maybe a nap".
;;              It tracks build metadata, calculates averages, and provides historical insights.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-duration (err u101))
(define-constant err-invalid-build-id (err u102))
(define-constant err-build-not-found (err u103))
(define-constant err-overflow (err u104))
(define-constant err-empty-string (err u105))
(define-constant max-string-length u256)
(define-constant min-build-duration u1)
(define-constant max-build-duration u86400) ;; 24 hours in seconds

;; data vars
(define-data-var total-build-count uint u0)
(define-data-var total-duration-sum uint u0)
(define-data-var longest-build-duration uint u0)
(define-data-var shortest-build-duration uint u86400)
(define-data-var last-build-timestamp uint u0)

;; data maps
(define-map build-records
  { build-id: uint }
  {
    duration: uint,
    timestamp: uint,
    pipeline-name: (string-ascii 128),
    commit-hash: (string-ascii 64),
    status: (string-ascii 32),
    triggered-by: principal
  }
)

(define-map pipeline-stats
  { pipeline-name: (string-ascii 128) }
  {
    total-builds: uint,
    total-duration: uint,
    avg-duration: uint,
    failure-count: uint
  }
)

(define-map daily-metrics
  { date: uint }
  {
    build-count: uint,
    total-duration: uint,
    peak-duration: uint
  }
)

;; private functions
(define-private (is-valid-duration (duration uint))
  (and (>= duration min-build-duration) (<= duration max-build-duration))
)

(define-private (is-valid-string (str (string-ascii 128)))
  (> (len str) u0)
)

(define-private (calculate-average (total uint) (count uint))
  (if (is-eq count u0)
    u0
    (/ total count)
  )
)

(define-private (get-current-day)
  (/ stacks-block-height u144) ;; Assuming ~10 min blocks, ~144 blocks per day
)

(define-private (update-pipeline-statistics (pipeline-name (string-ascii 128)) (duration uint) (is-success bool))
  (let
    (
      (current-stats (default-to
        { total-builds: u0, total-duration: u0, avg-duration: u0, failure-count: u0 }
        (map-get? pipeline-stats { pipeline-name: pipeline-name })
      ))
      (new-total-builds (+ (get total-builds current-stats) u1))
      (new-total-duration (+ (get total-duration current-stats) duration))
      (new-failure-count (if is-success
        (get failure-count current-stats)
        (+ (get failure-count current-stats) u1)
      ))
    )
    (map-set pipeline-stats
      { pipeline-name: pipeline-name }
      {
        total-builds: new-total-builds,
        total-duration: new-total-duration,
        avg-duration: (calculate-average new-total-duration new-total-builds),
        failure-count: new-failure-count
      }
    )
  )
)

(define-private (update-daily-metrics (duration uint))
  (let
    (
      (today (get-current-day))
      (current-metrics (default-to
        { build-count: u0, total-duration: u0, peak-duration: u0 }
        (map-get? daily-metrics { date: today })
      ))
      (new-peak (if (> duration (get peak-duration current-metrics))
        duration
        (get peak-duration current-metrics)
      ))
    )
    (map-set daily-metrics
      { date: today }
      {
        build-count: (+ (get build-count current-metrics) u1),
        total-duration: (+ (get total-duration current-metrics) duration),
        peak-duration: new-peak
      }
    )
  )
)

;; public functions
(define-public (record-build-time 
  (duration uint) 
  (pipeline-name (string-ascii 128)) 
  (commit-hash (string-ascii 64))
  (status (string-ascii 32))
)
  (let
    (
      (build-id (+ (var-get total-build-count) u1))
      (current-timestamp stacks-block-height)
      (is-success (is-eq status "success"))
    )
    (asserts! (is-valid-duration duration) err-invalid-duration)
    (asserts! (is-valid-string pipeline-name) err-empty-string)
    (asserts! (> (len commit-hash) u0) err-empty-string)
    
    ;; Update build record
    (map-set build-records
      { build-id: build-id }
      {
        duration: duration,
        timestamp: current-timestamp,
        pipeline-name: pipeline-name,
        commit-hash: commit-hash,
        status: status,
        triggered-by: tx-sender
      }
    )
    
    ;; Update global statistics
    (var-set total-build-count build-id)
    (var-set total-duration-sum (+ (var-get total-duration-sum) duration))
    (var-set last-build-timestamp current-timestamp)
    
    ;; Update longest build
    (if (> duration (var-get longest-build-duration))
      (var-set longest-build-duration duration)
      false
    )
    
    ;; Update shortest build
    (if (< duration (var-get shortest-build-duration))
      (var-set shortest-build-duration duration)
      false
    )
    
    ;; Update pipeline-specific stats
    (update-pipeline-statistics pipeline-name duration is-success)
    
    ;; Update daily metrics
    (update-daily-metrics duration)
    
    (ok build-id)
  )
)

;; read only functions
(define-read-only (get-build-record (build-id uint))
  (ok (map-get? build-records { build-id: build-id }))
)

(define-read-only (get-total-build-count)
  (ok (var-get total-build-count))
)

(define-read-only (get-average-build-time)
  (let
    (
      (count (var-get total-build-count))
      (total (var-get total-duration-sum))
    )
    (ok (calculate-average total count))
  )
)

(define-read-only (get-longest-build-duration)
  (ok (var-get longest-build-duration))
)

(define-read-only (get-shortest-build-duration)
  (ok (var-get shortest-build-duration))
)

(define-read-only (get-pipeline-statistics (pipeline-name (string-ascii 128)))
  (ok (map-get? pipeline-stats { pipeline-name: pipeline-name }))
)

(define-read-only (get-daily-metrics (date uint))
  (ok (map-get? daily-metrics { date: date }))
)

(define-read-only (get-todays-metrics)
  (let
    (
      (today (get-current-day))
    )
    (ok (map-get? daily-metrics { date: today }))
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-builds: (var-get total-build-count),
    total-duration: (var-get total-duration-sum),
    average-duration: (calculate-average (var-get total-duration-sum) (var-get total-build-count)),
    longest-build: (var-get longest-build-duration),
    shortest-build: (var-get shortest-build-duration),
    last-timestamp: (var-get last-build-timestamp)
  })
)

