;; title: house_painting_contractor_registry
;; version: 1.0.0
;; summary: Smart contract for House Painting Contractor Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-RATING u400)

(define-data-var contract-owner principal tx-sender)
(define-data-var total-contractors uint u0)

(define-map contractors
  { contractor-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    license-number: (string-ascii 50),
    rating: uint,
    total-jobs: uint,
    created-at: uint,
    is-active: bool
  }
)

(define-map contractor-addresses
  { address: principal }
  { contractor-id: uint }
)

(define-map job-history
  { job-id: uint }
  {
    contractor-id: uint,
    client: principal,
    amount: uint,
    completion-date: uint,
    rating-received: uint
  }
)

(define-data-var total-jobs uint u0)

(define-public (register-contractor (name (string-ascii 100)) (license (string-ascii 50)))
  (let ((contractor-id (+ (var-get total-contractors) u1)))
    (if (is-some (map-get? contractor-addresses { address: tx-sender }))
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set contractors
          { contractor-id: contractor-id }
          {
            owner: tx-sender,
            name: name,
            license-number: license,
            rating: u0,
            total-jobs: u0,
            created-at: burn-block-height,
            is-active: true
          }
        )
        (map-set contractor-addresses
          { address: tx-sender }
          { contractor-id: contractor-id }
        )
        (var-set total-contractors contractor-id)
        (ok contractor-id)
      )
    )
  )
)

(define-public (submit-job-completion (job-id uint) (contractor-id uint) (amount uint) (client-rating uint))
  (if (> client-rating u5)
    (err ERR-INVALID-RATING)
    (let ((contractor (map-get? contractors { contractor-id: contractor-id })))
      (if (is-none contractor)
        (err ERR-NOT-FOUND)
        (begin
          (map-set job-history
            { job-id: job-id }
            {
              contractor-id: contractor-id,
              client: tx-sender,
              amount: amount,
              completion-date: burn-block-height,
              rating-received: client-rating
            }
          )
          (var-set total-jobs (+ (var-get total-jobs) u1))
          (ok true)
        )
      )
    )
  )
)

(define-public (deactivate-contractor (contractor-id uint))
  (let ((contractor (map-get? contractors { contractor-id: contractor-id })))
    (if (is-none contractor)
      (err ERR-NOT-FOUND)
      (let ((contractor-data (unwrap-panic contractor)))
        (if (not (is-eq (get owner contractor-data) tx-sender))
          (err ERR-UNAUTHORIZED)
          (begin
            (map-set contractors
              { contractor-id: contractor-id }
              (merge contractor-data { is-active: false })
            )
            (ok true)
          )
        )
      )
    )
  )
)

(define-public (update-rating (contractor-id uint) (new-rating uint))
  (if (> new-rating u5)
    (err ERR-INVALID-RATING)
    (let ((contractor (map-get? contractors { contractor-id: contractor-id })))
      (if (is-none contractor)
        (err ERR-NOT-FOUND)
        (begin
          (map-set contractors
            { contractor-id: contractor-id }
            (merge (unwrap-panic contractor) { rating: new-rating })
          )
          (ok true)
        )
      )
    )
  )
)

(define-read-only (get-contractor-info (contractor-id uint))
  (map-get? contractors { contractor-id: contractor-id })
)

(define-read-only (get-contractor-by-address (address principal))
  (map-get? contractor-addresses { address: address })
)

(define-read-only (get-job-details (job-id uint))
  (map-get? job-history { job-id: job-id })
)
