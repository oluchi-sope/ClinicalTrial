;; title: ClinicalTrial
;; version: 1.0.0
;; summary: Multi-signature wallet for clinical trials requiring researcher, sponsor, and IRB approval
;; description: This contract manages funds for clinical trials with a 3-of-3 multisig requirement
;;              from researcher, sponsor, and IRB before executing any transaction.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-already-approved (err u102))
(define-constant err-proposal-not-found (err u103))
(define-constant err-proposal-expired (err u104))
(define-constant err-proposal-already-executed (err u105))
(define-constant err-insufficient-approvals (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-signers-not-set (err u108))
(define-constant err-signers-already-set (err u109))
(define-constant err-invalid-recipient (err u110))

;; Data Variables
(define-data-var proposal-nonce uint u0)
(define-data-var researcher (optional principal) none)
(define-data-var sponsor (optional principal) none)
(define-data-var irb (optional principal) none)
(define-data-var signers-initialized bool false)

;; Data Maps
(define-map proposals
  uint
  {
    recipient: principal,
    amount: uint,
    memo: (string-ascii 256),
    executed: bool,
    expiration: uint,
    created-by: principal
  }
)

(define-map approvals
  { proposal-id: uint, signer: principal }
  bool
)

;; Private Functions

(define-private (is-signer (address principal))
  (or
    (is-eq (some address) (var-get researcher))
    (is-eq (some address) (var-get sponsor))
    (is-eq (some address) (var-get irb))
  )
)

(define-private (has-approved (proposal-id uint) (signer principal))
  (default-to false (map-get? approvals { proposal-id: proposal-id, signer: signer }))
)

(define-private (count-approvals (proposal-id uint))
  (let
    (
      (researcher-addr (var-get researcher))
      (sponsor-addr (var-get sponsor))
      (irb-addr (var-get irb))
    )
    (+
      (if (and (is-some researcher-addr) (has-approved proposal-id (unwrap-panic researcher-addr))) u1 u0)
      (if (and (is-some sponsor-addr) (has-approved proposal-id (unwrap-panic sponsor-addr))) u1 u0)
      (if (and (is-some irb-addr) (has-approved proposal-id (unwrap-panic irb-addr))) u1 u0)
    )
  )
)

;; Read-Only Functions

(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-signers)
  {
    researcher: (var-get researcher),
    sponsor: (var-get sponsor),
    irb: (var-get irb)
  }
)

(define-read-only (get-approval-status (proposal-id uint))
  (let
    (
      (researcher-addr (var-get researcher))
      (sponsor-addr (var-get sponsor))
      (irb-addr (var-get irb))
    )
    {
      researcher-approved: (if (is-some researcher-addr) (has-approved proposal-id (unwrap-panic researcher-addr)) false),
      sponsor-approved: (if (is-some sponsor-addr) (has-approved proposal-id (unwrap-panic sponsor-addr)) false),
      irb-approved: (if (is-some irb-addr) (has-approved proposal-id (unwrap-panic irb-addr)) false),
      total-approvals: (count-approvals proposal-id)
    }
  )
)

(define-read-only (get-contract-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-read-only (is-signers-initialized)
  (var-get signers-initialized)
)

;; Public Functions

;; Initialize the three signers (can only be called once by contract owner)
(define-public (initialize-signers (researcher-addr principal) (sponsor-addr principal) (irb-addr principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get signers-initialized)) err-signers-already-set)
    (var-set researcher (some researcher-addr))
    (var-set sponsor (some sponsor-addr))
    (var-set irb (some irb-addr))
    (var-set signers-initialized true)
    (ok true)
  )
)

;; Deposit STX into the contract
(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (stx-transfer? amount tx-sender (as-contract tx-sender))
  )
)

;; Create a new spending proposal
(define-public (create-proposal (recipient principal) (amount uint) (memo (string-ascii 256)) (expiration uint))
  (let
    (
      (proposal-id (var-get proposal-nonce))
    )
    (asserts! (var-get signers-initialized) err-signers-not-set)
    (asserts! (is-signer tx-sender) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (not (is-eq recipient (as-contract tx-sender))) err-invalid-recipient)
    (asserts! (> expiration block-height) err-proposal-expired)

    (map-set proposals proposal-id {
      recipient: recipient,
      amount: amount,
      memo: memo,
      executed: false,
      expiration: expiration,
      created-by: tx-sender
    })

    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

;; Approve a proposal
(define-public (approve-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    (asserts! (var-get signers-initialized) err-signers-not-set)
    (asserts! (is-signer tx-sender) err-not-authorized)
    (asserts! (not (has-approved proposal-id tx-sender)) err-already-approved)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)
    (asserts! (< block-height (get expiration proposal)) err-proposal-expired)

    (map-set approvals { proposal-id: proposal-id, signer: tx-sender } true)
    (ok true)
  )
)

;; Execute a proposal if it has all required approvals
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (approval-count (count-approvals proposal-id))
    )
    (asserts! (var-get signers-initialized) err-signers-not-set)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)
    (asserts! (< block-height (get expiration proposal)) err-proposal-expired)
    (asserts! (>= approval-count u3) err-insufficient-approvals)

    ;; Mark as executed
    (map-set proposals proposal-id (merge proposal { executed: true }))

    ;; Transfer the funds
    (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal)))
  )
)

;; Revoke approval (only before execution)
(define-public (revoke-approval (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    (asserts! (var-get signers-initialized) err-signers-not-set)
    (asserts! (is-signer tx-sender) err-not-authorized)
    (asserts! (has-approved proposal-id tx-sender) err-not-authorized)
    (asserts! (not (get executed proposal)) err-proposal-already-executed)

    (map-delete approvals { proposal-id: proposal-id, signer: tx-sender })
    (ok true)
  )
)
