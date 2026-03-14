;; title: forest_trail_maintenance_registry
;; version: 1.0.0
;; summary: Smart contract for Forest Trail Maintenance Registry

;; Error codes
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-INPUT u400)
(define-constant ERR-ALREADY-EXISTS u409)

;; Data structures
(define-map trails
  { trail-id: uint }
  { name: (string-ascii 100), location: (string-ascii 150), difficulty: (string-ascii 20), created-by: principal, created-at: uint }
)

(define-map maintenance-records
  { record-id: uint }
  { trail-id: uint, maintenance-type: (string-ascii 50), completed-by: principal, completed-at: uint, notes: (string-ascii 200) }
)

(define-map trail-managers
  { trail-id: uint, manager: principal }
  { authorized: bool }
)

;; Data variables
(define-data-var next-trail-id uint u0)
(define-data-var next-record-id uint u0)

;; Register a new forest trail
(define-public (register-trail (name (string-ascii 100)) (location (string-ascii 150)) (difficulty (string-ascii 20)))
  (let ((trail-id (var-get next-trail-id)))
    (map-set trails
      { trail-id: trail-id }
      { name: name, location: location, difficulty: difficulty, created-by: tx-sender, created-at: burn-block-height }
    )
    (var-set next-trail-id (+ trail-id u1))
    (ok trail-id)
  )
)

;; Authorize a manager for a trail
(define-public (authorize-manager (trail-id uint) (manager principal))
  (let ((trail (map-get? trails { trail-id: trail-id })))
    (if (is-some trail)
      (if (is-eq tx-sender (get created-by (unwrap! trail (err ERR-NOT-FOUND))))
        (begin
          (map-set trail-managers { trail-id: trail-id, manager: manager } { authorized: true })
          (ok true)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Log maintenance work on a trail
(define-public (log-maintenance (trail-id uint) (maintenance-type (string-ascii 50)) (notes (string-ascii 200)))
  (let ((trail (map-get? trails { trail-id: trail-id })) (record-id (var-get next-record-id)))
    (if (is-some trail)
      (if (is-eq true (is-manager trail-id tx-sender))
        (begin
          (map-set maintenance-records
            { record-id: record-id }
            { trail-id: trail-id, maintenance-type: maintenance-type, completed-by: tx-sender, completed-at: burn-block-height, notes: notes }
          )
          (var-set next-record-id (+ record-id u1))
          (ok record-id)
        )
        (err ERR-UNAUTHORIZED)
      )
      (err ERR-NOT-FOUND)
    )
  )
)

;; Query trail details
(define-read-only (get-trail (trail-id uint))
  (map-get? trails { trail-id: trail-id })
)

;; Query maintenance records for a trail
(define-read-only (get-maintenance-record (record-id uint))
  (map-get? maintenance-records { record-id: record-id })
)

;; Check if principal is authorized as manager for a trail
(define-read-only (is-manager (trail-id uint) (manager principal))
  (match (map-get? trail-managers { trail-id: trail-id, manager: manager })
    authorized-entry (get authorized authorized-entry)
    false
  )
)
