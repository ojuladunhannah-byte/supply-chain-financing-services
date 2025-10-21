(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-insufficient-amount (err u104))

(define-map financing-requests
  { request-id: uint }
  {
    borrower: principal,
    financing-type: (string-ascii 30),
    amount: uint,
    status: (string-ascii 20),
    submitted-at: uint
  }
)

(define-map invoice-discounts
  { request-id: uint }
  {
    invoice-amount: uint,
    discount-rate: uint,
    advance-amount: uint,
    processed-at: uint
  }
)

(define-map payments
  { payment-id: uint }
  {
    request-id: uint,
    payer: principal,
    amount: uint,
    processed-at: uint
  }
)

(define-data-var request-nonce uint u0)
(define-data-var payment-nonce uint u0)

(define-read-only (get-financing-request (request-id uint))
  (map-get? financing-requests { request-id: request-id })
)

(define-read-only (get-invoice-discount (request-id uint))
  (map-get? invoice-discounts { request-id: request-id })
)

(define-read-only (get-payment (payment-id uint))
  (map-get? payments { payment-id: payment-id })
)

(define-public (submit-financing-request 
  (financing-type (string-ascii 30)) 
  (amount uint))
  (let
    (
      (request-id (+ (var-get request-nonce) u1))
    )
    (asserts! (> amount u0) err-insufficient-amount)
    (asserts! (is-none (map-get? financing-requests { request-id: request-id })) err-already-exists)
    (map-set financing-requests
      { request-id: request-id }
      {
        borrower: tx-sender,
        financing-type: financing-type,
        amount: amount,
        status: "pending",
        submitted-at: stacks-block-height
      }
    )
    (var-set request-nonce request-id)
    (ok request-id)
  )
)

(define-public (process-invoice-discount
  (request-id uint)
  (invoice-amount uint)
  (discount-rate uint)
  (advance-amount uint))
  (let
    (
      (request (unwrap! (map-get? financing-requests { request-id: request-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status request) "pending") err-invalid-status)
    (asserts! (> advance-amount u0) err-insufficient-amount)
    (map-set invoice-discounts
      { request-id: request-id }
      {
        invoice-amount: invoice-amount,
        discount-rate: discount-rate,
        advance-amount: advance-amount,
        processed-at: stacks-block-height
      }
    )
    (map-set financing-requests
      { request-id: request-id }
      (merge request { status: "approved" })
    )
    (ok true)
  )
)

(define-public (process-payment (request-id uint) (amount uint))
  (let
    (
      (request (unwrap! (map-get? financing-requests { request-id: request-id }) err-not-found))
      (payment-id (+ (var-get payment-nonce) u1))
    )
    (asserts! (> amount u0) err-insufficient-amount)
    (asserts! (is-eq (get status request) "approved") err-invalid-status)
    (map-set payments
      { payment-id: payment-id }
      {
        request-id: request-id,
        payer: tx-sender,
        amount: amount,
        processed-at: stacks-block-height
      }
    )
    (var-set payment-nonce payment-id)
    (ok payment-id)
  )
)

(define-public (update-request-status (request-id uint) (new-status (string-ascii 20)))
  (let
    (
      (request (unwrap! (map-get? financing-requests { request-id: request-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set financing-requests
      { request-id: request-id }
      (merge request { status: new-status })
    )
    (ok true)
  )
)


;; title: working-capital
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

