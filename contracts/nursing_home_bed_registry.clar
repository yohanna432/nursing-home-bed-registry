;; title: nursing_home_bed_registry
;; version: 1.0.0
;; summary: Smart contract for Nursing Home Bed Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-BED-OCCUPIED u1001)
(define-constant ERR-INVALID-FACILITY u1002)
(define-constant ERR-ALREADY-EXISTS u1003)

(define-map facilities { facility-id: uint } { name: (string-ascii 100), admin: principal, total-beds: uint, created-at: uint })

(define-map beds { facility-id: uint, bed-number: uint } { resident-name: (string-ascii 100), is-occupied: bool, admission-date: uint, notes: (string-ascii 256) })

(define-map residents { resident-id: uint } { name: (string-ascii 100), facility-id: uint, bed-number: uint, medical-conditions: (string-ascii 256), admission-date: uint })

(define-data-var facility-counter uint u0)
(define-data-var resident-counter uint u0)

(define-public (register-facility (facility-id uint) (name (string-ascii 100)) (total-beds uint))
  (let ((current-admin tx-sender))
    (match (map-get? facilities { facility-id: facility-id })
      entry (err ERR-ALREADY-EXISTS)
      (begin
        (map-set facilities { facility-id: facility-id } { name: name, admin: current-admin, total-beds: total-beds, created-at: burn-block-height })
        (var-set facility-counter (+ (var-get facility-counter) u1))
        (ok true)
      )
    )
  )
)

(define-public (admit-resident (facility-id uint) (bed-number uint) (resident-id uint) (resident-name (string-ascii 100)) (medical-conditions (string-ascii 256)))
  (let ((facility (map-get? facilities { facility-id: facility-id })))
    (match facility
      f (if (is-eq (get admin f) tx-sender)
          (let ((bed (map-get? beds { facility-id: facility-id, bed-number: bed-number })))
            (match bed
              b (if (get is-occupied b)
                  (err ERR-BED-OCCUPIED)
                  (begin
                    (map-set beds { facility-id: facility-id, bed-number: bed-number } { resident-name: resident-name, is-occupied: true, admission-date: burn-block-height, notes: "" })
                    (map-set residents { resident-id: resident-id } { name: resident-name, facility-id: facility-id, bed-number: bed-number, medical-conditions: medical-conditions, admission-date: burn-block-height })
                    (var-set resident-counter (+ (var-get resident-counter) u1))
                    (ok true)
                  )
                )
              (begin
                (map-set beds { facility-id: facility-id, bed-number: bed-number } { resident-name: resident-name, is-occupied: true, admission-date: burn-block-height, notes: "" })
                (map-set residents { resident-id: resident-id } { name: resident-name, facility-id: facility-id, bed-number: bed-number, medical-conditions: medical-conditions, admission-date: burn-block-height })
                (var-set resident-counter (+ (var-get resident-counter) u1))
                (ok true)
              )
            )
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-public (discharge-resident (facility-id uint) (bed-number uint))
  (let ((facility (map-get? facilities { facility-id: facility-id })))
    (match facility
      f (if (is-eq (get admin f) tx-sender)
          (let ((bed (map-get? beds { facility-id: facility-id, bed-number: bed-number })))
            (match bed
              b (begin
                  (map-set beds { facility-id: facility-id, bed-number: bed-number } { resident-name: "", is-occupied: false, admission-date: u0, notes: "" })
                  (ok true)
                )
              (err ERR-NOT-FOUND)
            )
          )
          (err ERR-UNAUTHORIZED)
        )
      (err ERR-NOT-FOUND)
    )
  )
)

(define-read-only (get-bed-status (facility-id uint) (bed-number uint))
  (map-get? beds { facility-id: facility-id, bed-number: bed-number })
)

(define-read-only (get-facility-info (facility-id uint))
  (map-get? facilities { facility-id: facility-id })
)

(define-read-only (get-resident-info (resident-id uint))
  (map-get? residents { resident-id: resident-id })
)
