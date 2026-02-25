;; title: workspace-dependency-nightmare-coefficient
;; version: 1.0.0
;; summary: Measures the cascading impact of dependency updates across monorepo workspaces
;; description: This contract tracks dependency update events and their ripple effects, documenting
;;              the nightmare scenario where one package update cascades into 900 files changed
;;              across 40 projects. It calculates the "nightmare coefficient" and provides
;;              dependency health metrics for monorepo management.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-update-id (err u201))
(define-constant err-update-not-found (err u202))
(define-constant err-invalid-package-name (err u203))
(define-constant err-invalid-version (err u204))
(define-constant err-overflow (err u205))
(define-constant err-invalid-impact (err u206))
(define-constant max-files-affected u10000)
(define-constant max-projects-affected u1000)
(define-constant nightmare-threshold u100) ;; Files affected threshold for "nightmare" classification

;; data vars
(define-data-var total-update-count uint u0)
(define-data-var total-files-affected uint u0)
(define-data-var total-projects-affected uint u0)
(define-data-var highest-impact-update-id uint u0)
(define-data-var highest-cascade-coefficient uint u0)
(define-data-var nightmare-incident-count uint u0)

;; data maps
(define-map dependency-updates
  { update-id: uint }
  {
    package-name: (string-ascii 128),
    old-version: (string-ascii 32),
    new-version: (string-ascii 32),
    files-affected: uint,
    projects-affected: uint,
    cascade-coefficient: uint,
    timestamp: uint,
    updated-by: principal,
    is-breaking: bool,
    is-nightmare: bool
  }
)

(define-map package-history
  { package-name: (string-ascii 128) }
  {
    update-count: uint,
    total-files-affected: uint,
    total-projects-affected: uint,
    last-update-id: uint,
    nightmare-count: uint
  }
)

(define-map cascade-severity-buckets
  { severity-level: (string-ascii 32) }
  {
    count: uint,
    min-coefficient: uint,
    max-coefficient: uint
  }
)

(define-map monthly-impact-stats
  { year-month: uint }
  {
    update-count: uint,
    total-cascade: uint,
    peak-cascade: uint,
    nightmare-count: uint
  }
)

;; private functions
(define-private (is-valid-package-name (name (string-ascii 128)))
  (> (len name) u0)
)

(define-private (is-valid-version (version (string-ascii 32)))
  (> (len version) u0)
)

(define-private (is-valid-impact (files uint) (projects uint))
  (and 
    (<= files max-files-affected)
    (<= projects max-projects-affected)
    (> files u0)
    (> projects u0)
  )
)

(define-private (calculate-cascade-coefficient (files uint) (projects uint))
  ;; Coefficient = (files * projects) / 10 to get a manageable number
  (/ (* files projects) u10)
)

(define-private (is-nightmare-update (files uint))
  (>= files nightmare-threshold)
)

(define-private (get-severity-level (coefficient uint))
  (if (<= coefficient u10)
    "minor"
    (if (<= coefficient u50)
      "moderate"
      (if (<= coefficient u200)
        "severe"
        "catastrophic"
      )
    )
  )
)

(define-private (get-year-month)
  ;; Simplified: use stacks-block-height / 4320 (assuming ~10min blocks, ~30 days)
  (/ stacks-block-height u4320)
)

(define-private (update-package-history 
  (package-name (string-ascii 128)) 
  (files uint) 
  (projects uint) 
  (update-id uint)
  (is-nightmare bool)
)
  (let
    (
      (current-history (default-to
        { update-count: u0, total-files-affected: u0, total-projects-affected: u0, last-update-id: u0, nightmare-count: u0 }
        (map-get? package-history { package-name: package-name })
      ))
      (new-nightmare-count (if is-nightmare
        (+ (get nightmare-count current-history) u1)
        (get nightmare-count current-history)
      ))
    )
    (map-set package-history
      { package-name: package-name }
      {
        update-count: (+ (get update-count current-history) u1),
        total-files-affected: (+ (get total-files-affected current-history) files),
        total-projects-affected: (+ (get total-projects-affected current-history) projects),
        last-update-id: update-id,
        nightmare-count: new-nightmare-count
      }
    )
  )
)

(define-private (update-severity-bucket (severity (string-ascii 32)) (coefficient uint))
  (let
    (
      (current-bucket (default-to
        { count: u0, min-coefficient: coefficient, max-coefficient: coefficient }
        (map-get? cascade-severity-buckets { severity-level: severity })
      ))
      (new-min (if (< coefficient (get min-coefficient current-bucket))
        coefficient
        (get min-coefficient current-bucket)
      ))
      (new-max (if (> coefficient (get max-coefficient current-bucket))
        coefficient
        (get max-coefficient current-bucket)
      ))
    )
    (map-set cascade-severity-buckets
      { severity-level: severity }
      {
        count: (+ (get count current-bucket) u1),
        min-coefficient: new-min,
        max-coefficient: new-max
      }
    )
  )
)

(define-private (update-monthly-stats (coefficient uint) (is-nightmare bool))
  (let
    (
      (month (get-year-month))
      (current-stats (default-to
        { update-count: u0, total-cascade: u0, peak-cascade: u0, nightmare-count: u0 }
        (map-get? monthly-impact-stats { year-month: month })
      ))
      (new-peak (if (> coefficient (get peak-cascade current-stats))
        coefficient
        (get peak-cascade current-stats)
      ))
      (new-nightmare-count (if is-nightmare
        (+ (get nightmare-count current-stats) u1)
        (get nightmare-count current-stats)
      ))
    )
    (map-set monthly-impact-stats
      { year-month: month }
      {
        update-count: (+ (get update-count current-stats) u1),
        total-cascade: (+ (get total-cascade current-stats) coefficient),
        peak-cascade: new-peak,
        nightmare-count: new-nightmare-count
      }
    )
  )
)

;; public functions
(define-public (record-dependency-update
  (package-name (string-ascii 128))
  (old-version (string-ascii 32))
  (new-version (string-ascii 32))
  (files-affected uint)
  (projects-affected uint)
  (is-breaking bool)
)
  (let
    (
      (update-id (+ (var-get total-update-count) u1))
      (cascade-coef (calculate-cascade-coefficient files-affected projects-affected))
      (is-nightmare (is-nightmare-update files-affected))
      (severity (get-severity-level cascade-coef))
    )
    (asserts! (is-valid-package-name package-name) err-invalid-package-name)
    (asserts! (is-valid-version old-version) err-invalid-version)
    (asserts! (is-valid-version new-version) err-invalid-version)
    (asserts! (is-valid-impact files-affected projects-affected) err-invalid-impact)
    
    ;; Store the update record
    (map-set dependency-updates
      { update-id: update-id }
      {
        package-name: package-name,
        old-version: old-version,
        new-version: new-version,
        files-affected: files-affected,
        projects-affected: projects-affected,
        cascade-coefficient: cascade-coef,
        timestamp: stacks-block-height,
        updated-by: tx-sender,
        is-breaking: is-breaking,
        is-nightmare: is-nightmare
      }
    )
    
    ;; Update global statistics
    (var-set total-update-count update-id)
    (var-set total-files-affected (+ (var-get total-files-affected) files-affected))
    (var-set total-projects-affected (+ (var-get total-projects-affected) projects-affected))
    
    ;; Track highest impact
    (if (> cascade-coef (var-get highest-cascade-coefficient))
      (begin
        (var-set highest-cascade-coefficient cascade-coef)
        (var-set highest-impact-update-id update-id)
      )
      false
    )
    
    ;; Track nightmare incidents
    (if is-nightmare
      (var-set nightmare-incident-count (+ (var-get nightmare-incident-count) u1))
      false
    )
    
    ;; Update package-specific history
    (update-package-history package-name files-affected projects-affected update-id is-nightmare)
    
    ;; Update severity buckets
    (update-severity-bucket severity cascade-coef)
    
    ;; Update monthly statistics
    (update-monthly-stats cascade-coef is-nightmare)
    
    (ok update-id)
  )
)

;; read only functions
(define-read-only (get-dependency-update (update-id uint))
  (ok (map-get? dependency-updates { update-id: update-id }))
)

(define-read-only (get-total-update-count)
  (ok (var-get total-update-count))
)

(define-read-only (get-average-cascade-impact)
  (let
    (
      (count (var-get total-update-count))
      (total-files (var-get total-files-affected))
    )
    (ok (if (is-eq count u0) u0 (/ total-files count)))
  )
)

(define-read-only (get-nightmare-incident-count)
  (ok (var-get nightmare-incident-count))
)

(define-read-only (get-highest-impact-update)
  (ok {
    update-id: (var-get highest-impact-update-id),
    cascade-coefficient: (var-get highest-cascade-coefficient)
  })
)

(define-read-only (get-package-history (package-name (string-ascii 128)))
  (ok (map-get? package-history { package-name: package-name }))
)

(define-read-only (get-severity-bucket (severity-level (string-ascii 32)))
  (ok (map-get? cascade-severity-buckets { severity-level: severity-level }))
)

(define-read-only (get-monthly-stats (year-month uint))
  (ok (map-get? monthly-impact-stats { year-month: year-month }))
)

(define-read-only (get-current-month-stats)
  (let
    (
      (month (get-year-month))
    )
    (ok (map-get? monthly-impact-stats { year-month: month }))
  )
)

(define-read-only (get-global-stats)
  (ok {
    total-updates: (var-get total-update-count),
    total-files-affected: (var-get total-files-affected),
    total-projects-affected: (var-get total-projects-affected),
    nightmare-incidents: (var-get nightmare-incident-count),
    highest-cascade: (var-get highest-cascade-coefficient)
  })
)

