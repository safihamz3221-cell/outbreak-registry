;; Disease Outbreak Registry Core Contract
;; Manages immutable disease outbreak reporting with authority control

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-not-found (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-invalid-coordinates (err u105))

;; Data Variables
(define-data-var outbreak-counter uint u0)
(define-data-var total-authorities uint u0)

;; Data Maps
(define-map authorities
  { authority-id: principal }
  {
    name: (string-ascii 100),
    organization: (string-ascii 150),
    country: (string-ascii 50),
    registered-at: uint,
    is-active: bool
  }
)

(define-map outbreak-reports
  { outbreak-id: uint }
  {
    reporter: principal,
    disease-name: (string-ascii 100),
    disease-type: (string-ascii 50),
    location-name: (string-ascii 200),
    latitude: int,
    longitude: int,
    affected-population: uint,
    reported-at: uint,
    status: (string-ascii 20),
    severity-level: uint,
    description: (string-ascii 500),
    last-updated: uint,
    is-verified: bool
  }
)

(define-map outbreak-updates
  { outbreak-id: uint, update-id: uint }
  {
    updater: principal,
    previous-status: (string-ascii 20),
    new-status: (string-ascii 20),
    update-notes: (string-ascii 300),
    updated-at: uint
  }
)

(define-map authority-stats
  { authority-id: principal }
  {
    total-reports: uint,
    active-reports: uint,
    verified-reports: uint
  }
)

;; Helper Functions
(define-private (is-valid-status (status (string-ascii 20)))
  (or (is-eq status "active")
      (is-eq status "contained")
      (is-eq status "resolved")
      (is-eq status "monitoring"))
)

(define-private (is-valid-coordinates (lat int) (lon int))
  (and (>= lat -90000000) (<= lat 90000000)
       (>= lon -180000000) (<= lon 180000000))
)

(define-private (is-authority (user principal))
  (match (map-get? authorities { authority-id: user })
    authority (get is-active authority)
    false
  )
)

;; Public Functions

;; Register Health Authority
(define-public (register-authority 
  (authority principal)
  (name (string-ascii 100))
  (organization (string-ascii 150))
  (country (string-ascii 50))
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? authorities { authority-id: authority })) err-already-exists)
    
    (map-set authorities
      { authority-id: authority }
      {
        name: name,
        organization: organization,
        country: country,
        registered-at: stacks-block-height,
        is-active: true
      }
    )
    
    (map-set authority-stats
      { authority-id: authority }
      {
        total-reports: u0,
        active-reports: u0,
        verified-reports: u0
      }
    )
    
    (var-set total-authorities (+ (var-get total-authorities) u1))
    (ok true)
  )
)

;; Deactivate Authority
(define-public (deactivate-authority (authority principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? authorities { authority-id: authority })
      authority-data
      (begin
        (map-set authorities
          { authority-id: authority }
          (merge authority-data { is-active: false })
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Report Disease Outbreak
(define-public (report-outbreak
  (disease-name (string-ascii 100))
  (disease-type (string-ascii 50))
  (location-name (string-ascii 200))
  (latitude int)
  (longitude int)
  (affected-population uint)
  (severity-level uint)
  (description (string-ascii 500))
)
  (let
    (
      (outbreak-id (+ (var-get outbreak-counter) u1))
      (reporter tx-sender)
    )
    (asserts! (is-authority reporter) err-unauthorized)
    (asserts! (is-valid-coordinates latitude longitude) err-invalid-coordinates)
    (asserts! (<= severity-level u5) (err u106))
    
    (map-set outbreak-reports
      { outbreak-id: outbreak-id }
      {
        reporter: reporter,
        disease-name: disease-name,
        disease-type: disease-type,
        location-name: location-name,
        latitude: latitude,
        longitude: longitude,
        affected-population: affected-population,
        reported-at: stacks-block-height,
        status: "active",
        severity-level: severity-level,
        description: description,
        last-updated: stacks-block-height,
        is-verified: false
      }
    )
    
    ;; Update authority stats
    (match (map-get? authority-stats { authority-id: reporter })
      stats
      (map-set authority-stats
        { authority-id: reporter }
        {
          total-reports: (+ (get total-reports stats) u1),
          active-reports: (+ (get active-reports stats) u1),
          verified-reports: (get verified-reports stats)
        }
      )
      false
    )
    
    (var-set outbreak-counter outbreak-id)
    (ok outbreak-id)
  )
)

;; Update Outbreak Status
(define-public (update-outbreak-status
  (outbreak-id uint)
  (new-status (string-ascii 20))
  (update-notes (string-ascii 300))
)
  (let
    (
      (updater tx-sender)
    )
    (asserts! (is-authority updater) err-unauthorized)
    (asserts! (is-valid-status new-status) err-invalid-status)
    
    (match (map-get? outbreak-reports { outbreak-id: outbreak-id })
      outbreak-data
      (let
        (
          (previous-status (get status outbreak-data))
          (update-id u1) ;; Simplified - would count actual updates in full implementation
        )
        (map-set outbreak-reports
          { outbreak-id: outbreak-id }
          (merge outbreak-data {
            status: new-status,
            last-updated: stacks-block-height
          })
        )
        
        (map-set outbreak-updates
          { outbreak-id: outbreak-id, update-id: (+ update-id u1) }
          {
            updater: updater,
            previous-status: previous-status,
            new-status: new-status,
            update-notes: update-notes,
            updated-at: stacks-block-height
          }
        )
        
        ;; Update active reports count if status changed to resolved
        (if (and (not (is-eq previous-status "resolved")) (is-eq new-status "resolved"))
          (match (map-get? authority-stats { authority-id: (get reporter outbreak-data) })
            stats
            (map-set authority-stats
              { authority-id: (get reporter outbreak-data) }
              (merge stats { active-reports: (- (get active-reports stats) u1) })
            )
            false
          )
          true
        )
        
        (ok true)
      )
      err-not-found
    )
  )
)

;; Verify Outbreak Report
(define-public (verify-outbreak (outbreak-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (match (map-get? outbreak-reports { outbreak-id: outbreak-id })
      outbreak-data
      (begin
        (map-set outbreak-reports
          { outbreak-id: outbreak-id }
          (merge outbreak-data { is-verified: true })
        )
        
        ;; Update verified reports count
        (match (map-get? authority-stats { authority-id: (get reporter outbreak-data) })
          stats
          (map-set authority-stats
            { authority-id: (get reporter outbreak-data) }
            (merge stats { verified-reports: (+ (get verified-reports stats) u1) })
          )
          false
        )
        
        (ok true)
      )
      err-not-found
    )
  )
)

;; Read-Only Functions

;; Get Outbreak by ID
(define-read-only (get-outbreak-by-id (outbreak-id uint))
  (map-get? outbreak-reports { outbreak-id: outbreak-id })
)

;; Get Authority Info
(define-read-only (get-authority-info (authority principal))
  (map-get? authorities { authority-id: authority })
)

;; Get Authority Stats
(define-read-only (get-authority-stats (authority principal))
  (map-get? authority-stats { authority-id: authority })
)

;; Get Total Outbreak Count
(define-read-only (get-total-outbreaks)
  (var-get outbreak-counter)
)

;; Get Total Authorities
(define-read-only (get-total-authorities)
  (var-get total-authorities)
)

;; Get Outbreak Update Count
(define-read-only (get-outbreak-update-count (outbreak-id uint))
  (let
    (
      (counter u0)
    )
    (fold check-update-exists (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) counter)
  )
)

(define-private (check-update-exists (update-id uint) (counter uint))
  (if (is-some (map-get? outbreak-updates { outbreak-id: u1, update-id: update-id }))
    (+ counter u1)
    counter
  )
)

;; Get Outbreak Update
(define-read-only (get-outbreak-update (outbreak-id uint) (update-id uint))
  (map-get? outbreak-updates { outbreak-id: outbreak-id, update-id: update-id })
)

;; Check if user is authorized authority
(define-read-only (is-authorized-authority (user principal))
  (is-authority user)
)

