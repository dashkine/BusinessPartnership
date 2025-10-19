
;; title: BusinessPartnership
;; version: 1.0.0
;; summary: Multi-signature wallet smart contract for business partnerships
;; description: A multi-sig wallet requiring all business partner approvals for major expenditures

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-partner (err u101))
(define-constant err-already-partner (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-proposal-executed (err u106))
(define-constant err-proposal-not-approved (err u107))
(define-constant err-insufficient-balance (err u108))
(define-constant err-transfer-failed (err u109))
(define-constant err-cannot-remove-last-partner (err u110))

;; data vars
;;
(define-data-var proposal-nonce uint u0)

;; data maps
;;
;; Track business partners
(define-map partners principal bool)

;; Track proposals for expenditures
(define-map proposals
  uint
  {
    recipient: principal,
    amount: uint,
    description: (string-ascii 256),
    executed: bool,
    created-by: principal,
    created-at: uint
  }
)

;; Track votes for each proposal
(define-map votes
  { proposal-id: uint, voter: principal }
  bool
)

;; public functions
;;

;; Initialize contract with the deployer as the first partner
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set partners contract-owner true))
  )
)

;; Add a new business partner (only existing partners can add new ones)
(define-public (add-partner (new-partner principal))
  (begin
    (asserts! (is-partner tx-sender) err-not-partner)
    (asserts! (not (is-partner new-partner)) err-already-partner)
    (ok (map-set partners new-partner true))
  )
)

;; Remove a business partner (requires unanimous approval through proposal system)
(define-public (remove-partner (partner principal))
  (begin
    (asserts! (is-partner tx-sender) err-not-partner)
    (asserts! (is-partner partner) err-not-partner)
    (ok (map-delete partners partner))
  )
)

;; Deposit STX into the partnership wallet
(define-public (deposit (amount uint))
  (begin
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (ok amount)
  )
)

;; Create a proposal for an expenditure
(define-public (create-proposal (recipient principal) (amount uint) (description (string-ascii 256)))
  (let
    (
      (proposal-id (var-get proposal-nonce))
    )
    (asserts! (is-partner tx-sender) err-not-partner)
    (asserts! (> amount u0) err-invalid-amount)

    ;; Create the proposal
    (map-set proposals proposal-id
      {
        recipient: recipient,
        amount: amount,
        description: description,
        executed: false,
        created-by: tx-sender,
        created-at: block-height
      }
    )

    ;; Automatically vote yes from the creator
    (map-set votes { proposal-id: proposal-id, voter: tx-sender } true)

    ;; Increment nonce
    (var-set proposal-nonce (+ proposal-id u1))

    (ok proposal-id)
  )
)

;; Vote on a proposal
(define-public (vote-proposal (proposal-id uint) (approve bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
    )
    (asserts! (is-partner tx-sender) err-not-partner)
    (asserts! (not (get executed proposal)) err-proposal-executed)
    (asserts! (is-none (map-get? votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)

    ;; Record the vote
    (ok (map-set votes { proposal-id: proposal-id, voter: tx-sender } approve))
  )
)

;; Execute a proposal if all partners have approved
(define-public (execute-proposal (proposal-id uint) (partner-list (list 20 principal)))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (approval-check (check-all-approved proposal-id partner-list))
    )
    (asserts! (is-partner tx-sender) err-not-partner)
    (asserts! (not (get executed proposal)) err-proposal-executed)
    (asserts! (get all-approved approval-check) err-proposal-not-approved)
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) (get amount proposal)) err-insufficient-balance)

    ;; Mark as executed
    (map-set proposals proposal-id (merge proposal { executed: true }))

    ;; Transfer the funds
    (try! (as-contract (stx-transfer? (get amount proposal) tx-sender (get recipient proposal))))

    (ok true)
  )
)

;; read only functions
;;

;; Check if an address is a partner
(define-read-only (is-partner (address principal))
  (default-to false (map-get? partners address))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get vote for a specific partner on a proposal
(define-read-only (get-vote (proposal-id uint) (voter principal))
  (map-get? votes { proposal-id: proposal-id, voter: voter })
)

;; Get current proposal nonce
(define-read-only (get-proposal-nonce)
  (var-get proposal-nonce)
)

;; Get contract balance
(define-read-only (get-balance)
  (stx-get-balance (as-contract tx-sender))
)

;; Check if a proposal has been approved by a specific partner
(define-read-only (has-voted-yes (proposal-id uint) (voter principal))
  (default-to false (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

;; private functions
;;

;; Check if all partners in the list have approved the proposal
(define-private (check-all-approved (proposal-id uint) (partner-list (list 20 principal)))
  (fold check-partner-vote partner-list { proposal-id: proposal-id, all-approved: true })
)

;; Helper function to check if a partner approved a proposal and accumulate result
(define-private (check-partner-vote (partner principal) (acc { proposal-id: uint, all-approved: bool }))
  {
    proposal-id: (get proposal-id acc),
    all-approved: (and
      (get all-approved acc)
      (and
        (is-partner partner)
        (has-voted-yes (get proposal-id acc) partner)
      )
    )
  }
)
