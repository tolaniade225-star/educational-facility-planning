;; Educational Facility Planning Smart Contract
;; Manages school design projects, capacity planning, and construction coordination

;; Define constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_FACILITY_NOT_FOUND (err u101))
(define-constant ERR_INVALID_CAPACITY (err u102))
(define-constant ERR_DUPLICATE_FACILITY (err u103))

;; Define data variables
(define-data-var next-facility-id uint u0)

;; Define maps
(define-map facility-registry
  { facility-id: uint }
  {
    name: (string-ascii 100),
    location: (string-ascii 150),
    capacity: uint,
    construction-status: (string-ascii 20),
    modernization-needed: bool,
    space-utilization: uint,
    owner: principal
  }
)

(define-map facility-budgets
  { facility-id: uint }
  {
    total-budget: uint,
    allocated-amount: uint,
    remaining-budget: uint
  }
)

;; Public functions

;; Register a new educational facility
(define-public (register-facility (name (string-ascii 100)) (location (string-ascii 150)) (capacity uint))
  (let
    (
      (facility-id (var-get next-facility-id))
    )
    (asserts! (> capacity u0) ERR_INVALID_CAPACITY)
    (map-set facility-registry
      { facility-id: facility-id }
      {
        name: name,
        location: location,
        capacity: capacity,
        construction-status: "planning",
        modernization-needed: false,
        space-utilization: u0,
        owner: tx-sender
      }
    )
    (var-set next-facility-id (+ facility-id u1))
    (ok facility-id)
  )
)

;; Update facility capacity planning
(define-public (update-capacity-plan (facility-id uint) (new-capacity uint) (utilization uint))
  (let
    (
      (facility (unwrap! (map-get? facility-registry { facility-id: facility-id }) ERR_FACILITY_NOT_FOUND))
    )
    (asserts! (is-eq (get owner facility) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (> new-capacity u0) ERR_INVALID_CAPACITY)
    (map-set facility-registry
      { facility-id: facility-id }
      (merge facility {
        capacity: new-capacity,
        space-utilization: utilization
      })
    )
    (ok true)
  )
)

;; Update construction status
(define-public (update-construction-status (facility-id uint) (status (string-ascii 20)))
  (let
    (
      (facility (unwrap! (map-get? facility-registry { facility-id: facility-id }) ERR_FACILITY_NOT_FOUND))
    )
    (asserts! (is-eq (get owner facility) tx-sender) ERR_UNAUTHORIZED)
    (map-set facility-registry
      { facility-id: facility-id }
      (merge facility { construction-status: status })
    )
    (ok true)
  )
)

;; Mark facility for modernization
(define-public (mark-for-modernization (facility-id uint))
  (let
    (
      (facility (unwrap! (map-get? facility-registry { facility-id: facility-id }) ERR_FACILITY_NOT_FOUND))
    )
    (asserts! (is-eq (get owner facility) tx-sender) ERR_UNAUTHORIZED)
    (map-set facility-registry
      { facility-id: facility-id }
      (merge facility { modernization-needed: true })
    )
    (ok true)
  )
)

;; Set facility budget
(define-public (set-facility-budget (facility-id uint) (total-budget uint))
  (let
    (
      (facility (unwrap! (map-get? facility-registry { facility-id: facility-id }) ERR_FACILITY_NOT_FOUND))
    )
    (asserts! (is-eq (get owner facility) tx-sender) ERR_UNAUTHORIZED)
    (map-set facility-budgets
      { facility-id: facility-id }
      {
        total-budget: total-budget,
        allocated-amount: u0,
        remaining-budget: total-budget
      }
    )
    (ok true)
  )
)

;; Allocate budget for construction/modernization
(define-public (allocate-budget (facility-id uint) (amount uint))
  (let
    (
      (facility (unwrap! (map-get? facility-registry { facility-id: facility-id }) ERR_FACILITY_NOT_FOUND))
      (budget-info (unwrap! (map-get? facility-budgets { facility-id: facility-id }) ERR_FACILITY_NOT_FOUND))
    )
    (asserts! (is-eq (get owner facility) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (<= amount (get remaining-budget budget-info)) ERR_INVALID_CAPACITY)
    (map-set facility-budgets
      { facility-id: facility-id }
      {
        total-budget: (get total-budget budget-info),
        allocated-amount: (+ (get allocated-amount budget-info) amount),
        remaining-budget: (- (get remaining-budget budget-info) amount)
      }
    )
    (ok true)
  )
)

;; Read-only functions

;; Get facility details
(define-read-only (get-facility (facility-id uint))
  (map-get? facility-registry { facility-id: facility-id })
)

;; Get facility budget information
(define-read-only (get-facility-budget (facility-id uint))
  (map-get? facility-budgets { facility-id: facility-id })
)

;; Get total number of registered facilities
(define-read-only (get-facility-count)
  (var-get next-facility-id)
)

;; Check if facility needs modernization
(define-read-only (needs-modernization (facility-id uint))
  (match (map-get? facility-registry { facility-id: facility-id })
    facility (get modernization-needed facility)
    false
  )
)

