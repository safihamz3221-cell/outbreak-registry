;; Disease Outbreak Analytics Contract
;; Provides analysis and reporting functions for outbreak data

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u200))
(define-constant err-invalid-parameters (err u201))
(define-constant max-search-results u50)

;; Data Variables
(define-data-var global-stats-last-updated uint u0)

;; Data Maps for Analytics
(define-map regional-stats
  { region: (string-ascii 100) }
  {
    total-outbreaks: uint,
    active-outbreaks: uint,
    resolved-outbreaks: uint,
    total-affected: uint,
    last-outbreak: uint
  }
)

(define-map disease-stats
  { disease-type: (string-ascii 50) }
  {
    total-outbreaks: uint,
    active-outbreaks: uint,
    total-affected: uint,
    severity-average: uint,
    first-reported: uint,
    last-reported: uint
  }
)

(define-map monthly-stats
  { year: uint, month: uint }
  {
    new-outbreaks: uint,
    resolved-outbreaks: uint,
    total-affected: uint
  }
)

(define-map severity-distribution
  { severity-level: uint }
  {
    outbreak-count: uint,
    total-affected: uint
  }
)

;; Helper Functions
(define-private (extract-region-from-location (location (string-ascii 200)))
  ;; Simple region extraction - in real implementation would parse location
  ;; For demo purposes, return first 20 characters as region
  (unwrap-panic (as-max-len? location u20))
)

(define-private (get-month-from-height (height uint))
  ;; Simplified month calculation - assumes 144 blocks per day, 30 days per month
  ;; This is for demo purposes only
  (/ height u4320)
)

(define-private (get-year-from-height (height uint))
  ;; Simplified year calculation - assumes 144 blocks per day, 365 days per year
  ;; This is for demo purposes only
  (+ u2021 (/ height u52560))
)

(define-private (is-in-coordinate-range 
  (target-lat int) (target-lon int)
  (lat-min int) (lat-max int)
  (lon-min int) (lon-max int)
)
  (and (>= target-lat lat-min) (<= target-lat lat-max)
       (>= target-lon lon-min) (<= target-lon lon-max))
)

;; Public Functions for Analytics Updates

;; Update Regional Statistics
(define-public (update-regional-stats 
  (region (string-ascii 100))
  (outbreak-count uint)
  (active-count uint)
  (resolved-count uint)
  (affected-population uint)
)
  (begin
    ;; This would typically be called by the core contract
    ;; For demo purposes, allowing direct updates
    (map-set regional-stats
      { region: region }
      {
        total-outbreaks: outbreak-count,
        active-outbreaks: active-count,
        resolved-outbreaks: resolved-count,
        total-affected: affected-population,
        last-outbreak: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Update Disease Statistics
(define-public (update-disease-stats
  (disease-type (string-ascii 50))
  (total-outbreaks uint)
  (active-outbreaks uint)
  (total-affected uint)
  (avg-severity uint)
)
  (begin
    (map-set disease-stats
      { disease-type: disease-type }
      {
        total-outbreaks: total-outbreaks,
        active-outbreaks: active-outbreaks,
        total-affected: total-affected,
        severity-average: avg-severity,
        first-reported: stacks-block-height,
        last-reported: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Read-Only Analytics Functions

;; Get Outbreaks by Region
(define-read-only (get-outbreaks-by-region (region (string-ascii 100)))
  (map-get? regional-stats { region: region })
)

;; Get Disease Statistics
(define-read-only (get-disease-statistics (disease-type (string-ascii 50)))
  (map-get? disease-stats { disease-type: disease-type })
)

;; Get Monthly Statistics
(define-read-only (get-monthly-statistics (year uint) (month uint))
  (map-get? monthly-stats { year: year, month: month })
)

;; Get Severity Distribution
(define-read-only (get-severity-distribution (severity uint))
  (map-get? severity-distribution { severity-level: severity })
)

;; Calculate Outbreak Risk Score
(define-read-only (calculate-risk-score 
  (active-outbreaks uint)
  (population-affected uint)
  (average-severity uint)
)
  (let
    (
      (base-score (* active-outbreaks u10))
      (population-factor (/ population-affected u1000))
      (severity-multiplier (+ u1 average-severity))
    )
    (* (* base-score population-factor) severity-multiplier)
  )
)

;; Generate Outbreak Summary Report
(define-read-only (generate-outbreak-summary)
  {
    timestamp: stacks-block-height,
    total-regions-affected: u0, ;; Would calculate from regional-stats in full implementation
    total-disease-types: u0,     ;; Would calculate from disease-stats in full implementation
    highest-risk-region: "Unknown",
    most-common-disease: "Unknown",
    global-risk-level: u1
  }
)

;; Advanced Analytics Functions

;; Find Outbreaks in Coordinate Range
(define-read-only (find-outbreaks-in-area
  (lat-min int) (lat-max int)
  (lon-min int) (lon-max int)
)
  ;; In a full implementation, this would iterate through outbreak reports
  ;; and filter by coordinates. For demo, returning placeholder data.
  {
    search-area: { lat-min: lat-min, lat-max: lat-max, lon-min: lon-min, lon-max: lon-max },
    outbreak-count: u0,
    active-count: u0,
    total-affected: u0
  }
)

;; Get Outbreak Trends
(define-read-only (get-outbreak-trends (months-back uint))
  (let
    (
      (current-height stacks-block-height)
      (months-in-blocks (* months-back u4320))
      (start-height (- current-height months-in-blocks))
    )
    {
      period-start: start-height,
      period-end: current-height,
      trend-direction: "stable", ;; Would calculate actual trend
      new-outbreaks: u0,
      resolved-outbreaks: u0,
      net-change: u0
    }
  )
)

;; Predict Outbreak Risk
(define-read-only (predict-outbreak-risk 
  (region (string-ascii 100))
  (season uint)
)
  (match (map-get? regional-stats { region: region })
    stats
    (let
      (
        (historical-rate (get total-outbreaks stats))
        (current-active (get active-outbreaks stats))
        (seasonal-factor (+ u1 (/ season u4)))
      )
      {
        region: region,
        risk-level: (* (+ historical-rate current-active) seasonal-factor),
        confidence: u75,
        recommendation: "Monitor closely"
      }
    )
    {
      region: region,
      risk-level: u0,
      confidence: u0,
      recommendation: "Insufficient data"
    }
  )
)

;; Get Top Affected Regions
(define-read-only (get-top-affected-regions (limit uint))
  ;; Simplified implementation - would sort and limit in full version
  (list
    { rank: u1, region: "Region-A", total-affected: u1000, active-outbreaks: u3 }
    { rank: u2, region: "Region-B", total-affected: u750, active-outbreaks: u2 }
    { rank: u3, region: "Region-C", total-affected: u500, active-outbreaks: u1 }
  )
)

;; Get Disease Outbreak Patterns
(define-read-only (get-disease-patterns (disease (string-ascii 50)))
  (match (map-get? disease-stats { disease-type: disease })
    stats
    {
      disease-name: disease,
      outbreak-frequency: (get total-outbreaks stats),
      average-affected: (let ((total (get total-outbreaks stats)))
                          (if (> total u0) (/ (get total-affected stats) total) u0)),
      severity-trend: (get severity-average stats),
      geographic-spread: "Multiple regions", ;; Would calculate from actual data
      seasonality: "Year-round"              ;; Would analyze temporal patterns
    }
    {
      disease-name: disease,
      outbreak-frequency: u0,
      average-affected: u0,
      severity-trend: u0,
      geographic-spread: "No data",
      seasonality: "Unknown"
    }
  )
)

;; Calculate Response Effectiveness
(define-read-only (calculate-response-effectiveness 
  (initial-affected uint)
  (final-affected uint)
  (response-time-hours uint)
)
  (let
    (
      (containment-ratio (if (> initial-affected u0)
                           (/ (* (- initial-affected final-affected) u100) initial-affected)
                           u0))
      (time-factor (if (<= response-time-hours u24) u100 
                     (let ((calculated (- u100 (/ response-time-hours u2))))
                       (if (> calculated u10) calculated u10))))
    )
    {
      containment-effectiveness: containment-ratio,
      response-time-score: time-factor,
      overall-effectiveness: (/ (+ containment-ratio time-factor) u2)
    }
  )
)

;; Export Data for External Analysis
(define-read-only (export-analytics-data (data-type (string-ascii 20)))
  (if (is-eq data-type "summary")
    {
      export-type: "summary",
      timestamp: stacks-block-height,
      total-outbreaks: u0,    ;; Would pull from actual data
      active-outbreaks: u0,
      total-affected: u0,
      error: "none"
    }
    {
      export-type: "unknown",
      timestamp: stacks-block-height,
      total-outbreaks: u0,
      active-outbreaks: u0,
      total-affected: u0,
      error: "Invalid data type requested"
    }
  )
)

