;; title: cleaning_supply_distributor_registry
;; version: 1.0.0
;; summary: Smart contract for Cleaning Supply Distributor Registry

;; Error constants
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-UNAUTHORIZED (err u401))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-INVALID-INPUT (err u400))

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var total-distributors uint u0)

;; Distributor data structure
(define-map distributors
  { distributor-id: uint }
  {
    name: (string-ascii 100),
    address: (string-ascii 200),
    phone: (string-ascii 20),
    email: (string-ascii 100),
    registered-at: uint,
    status: (string-ascii 10),
    rating: uint
  }
)

;; Distributor account map
(define-map distributor-accounts
  { account: principal }
  { distributor-id: uint }
)

;; Supply inventory map
(define-map inventory
  { distributor-id: uint, product-name: (string-ascii 50) }
  { quantity: uint, price-per-unit: uint, last-updated: uint }
)

;; Register a new distributor
(define-public (register-distributor (name (string-ascii 100)) (address (string-ascii 200)) (phone (string-ascii 20)) (email (string-ascii 100)))
  (let
    (
      (distributor-id (+ (var-get total-distributors) u1))
    )
    (if (is-some (map-get? distributor-accounts { account: tx-sender }))
      ERR-ALREADY-EXISTS
      (begin
        (map-set distributors
          { distributor-id: distributor-id }
          {
            name: name,
            address: address,
            phone: phone,
            email: email,
            registered-at: burn-block-height,
            status: "active",
            rating: u0
          }
        )
        (map-set distributor-accounts
          { account: tx-sender }
          { distributor-id: distributor-id }
        )
        (var-set total-distributors distributor-id)
        (ok distributor-id)
      )
    )
  )
)

;; Update distributor information
(define-public (update-distributor (distributor-id uint) (new-name (string-ascii 100)) (new-address (string-ascii 200)))
  (let
    (
      (current (map-get? distributors { distributor-id: distributor-id }))
    )
    (match current
      distributor-data
      (if (is-eq tx-sender (var-get contract-owner))
        (begin
          (map-set distributors
            { distributor-id: distributor-id }
            (merge distributor-data { name: new-name, address: new-address })
          )
          (ok true)
        )
        ERR-UNAUTHORIZED
      )
      ERR-NOT-FOUND
    )
  )
)

;; Add or update inventory for a distributor
(define-public (update-inventory (product-name (string-ascii 50)) (quantity uint) (price-per-unit uint))
  (let
    (
      (account-info (map-get? distributor-accounts { account: tx-sender }))
    )
    (match account-info
      info
      (begin
        (map-set inventory
          { distributor-id: (get distributor-id info), product-name: product-name }
          { quantity: quantity, price-per-unit: price-per-unit, last-updated: burn-block-height }
        )
        (ok true)
      )
      ERR-UNAUTHORIZED
    )
  )
)

;; Rate a distributor
(define-public (rate-distributor (distributor-id uint) (rating uint))
  (if (or (> rating u5) (< rating u1))
    ERR-INVALID-INPUT
    (let
      (
        (current (map-get? distributors { distributor-id: distributor-id }))
      )
      (match current
        distributor-data
        (begin
          (map-set distributors
            { distributor-id: distributor-id }
            (merge distributor-data { rating: rating })
          )
          (ok true)
        )
        ERR-NOT-FOUND
      )
    )
  )
)

;; Query distributor info
(define-read-only (get-distributor (distributor-id uint))
  (map-get? distributors { distributor-id: distributor-id })
)

;; Query inventory
(define-read-only (get-inventory (distributor-id uint) (product-name (string-ascii 50)))
  (map-get? inventory { distributor-id: distributor-id, product-name: product-name })
)

;; Get total registered distributors
(define-read-only (get-total-distributors)
  (ok (var-get total-distributors))
)
