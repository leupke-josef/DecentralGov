
;; title: DecentralGov
;; version: 1.0.0
;; summary: A comprehensive DAO governance platform for protocol upgrades and treasury management
;; description: This contract enables decentralized governance through proposal creation, voting,
;;              treasury management, and protocol upgrade mechanisms

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u101))
(define-constant ERR_PROPOSAL_EXPIRED (err u102))
(define-constant ERR_PROPOSAL_NOT_ACTIVE (err u103))
(define-constant ERR_ALREADY_VOTED (err u104))
(define-constant ERR_INSUFFICIENT_BALANCE (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))
(define-constant ERR_PROPOSAL_NOT_PASSED (err u107))
(define-constant ERR_PROPOSAL_ALREADY_EXECUTED (err u108))

(define-constant VOTING_PERIOD u1008) ;; ~1 week in blocks
(define-constant MIN_PROPOSAL_THRESHOLD u1000) ;; Minimum tokens needed to create proposal
(define-constant QUORUM_THRESHOLD u5000) ;; 50% quorum requirement (basis points)

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var treasury-balance uint u0)
(define-data-var governance-token-supply uint u1000000) ;; 1 million initial supply

;; data maps
(define-map proposals uint {
    proposer: principal,
    title: (string-utf8 100),
    description: (string-utf8 500),
    proposal-type: (string-ascii 20), ;; "treasury", "upgrade", "parameter"
    target-contract: (optional principal),
    function-name: (optional (string-ascii 50)),
    amount: (optional uint),
    recipient: (optional principal),
    start-block: uint,
    end-block: uint,
    votes-for: uint,
    votes-against: uint,
    executed: bool,
    passed: bool
})

(define-map user-votes {proposal-id: uint, voter: principal} {
    vote: bool, ;; true = for, false = against
    voting-power: uint
})

(define-map governance-tokens principal uint)
(define-map delegated-votes principal principal) ;; delegator -> delegate

;; public functions

;; Initialize governance tokens for a user (for demo purposes)
(define-public (mint-governance-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (map-set governance-tokens recipient
            (+ (default-to u0 (map-get? governance-tokens recipient)) amount))
        (var-set governance-token-supply (+ (var-get governance-token-supply) amount))
        (ok true)
    )
)

;; Create a new governance proposal
(define-public (create-proposal
    (title (string-utf8 100))
    (description (string-utf8 500))
    (proposal-type (string-ascii 20))
    (target-contract (optional principal))
    (function-name (optional (string-ascii 50)))
    (amount (optional uint))
    (recipient (optional principal))
)
    (let (
        (proposal-id (+ (var-get proposal-counter) u1))
        (user-balance (default-to u0 (map-get? governance-tokens tx-sender)))
    )
        (asserts! (>= user-balance MIN_PROPOSAL_THRESHOLD) ERR_INSUFFICIENT_BALANCE)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            proposal-type: proposal-type,
            target-contract: target-contract,
            function-name: function-name,
            amount: amount,
            recipient: recipient,
            start-block: block-height,
            end-block: (+ block-height VOTING_PERIOD),
            votes-for: u0,
            votes-against: u0,
            executed: false,
            passed: false
        })

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
        (user-voting-power (get-voting-power tx-sender))
        (vote-key {proposal-id: proposal-id, voter: tx-sender})
    )
        (asserts! (is-none (map-get? user-votes vote-key)) ERR_ALREADY_VOTED)
        (asserts! (<= block-height (get end-block proposal)) ERR_PROPOSAL_EXPIRED)
        (asserts! (>= block-height (get start-block proposal)) ERR_PROPOSAL_NOT_ACTIVE)
        (asserts! (> user-voting-power u0) ERR_INSUFFICIENT_BALANCE)

        ;; Record the vote
        (map-set user-votes vote-key {
            vote: vote-for,
            voting-power: user-voting-power
        })

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) user-voting-power)
                    (get votes-for proposal)
                ),
                votes-against: (if vote-for
                    (get votes-against proposal)
                    (+ (get votes-against proposal) user-voting-power)
                )
            })
        )

        (ok true)
    )
)

;; Execute a passed proposal
(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal (unwrap! (map-get? proposals proposal-id) ERR_PROPOSAL_NOT_FOUND))
    )
        (asserts! (> block-height (get end-block proposal)) ERR_PROPOSAL_NOT_ACTIVE)
        (asserts! (not (get executed proposal)) ERR_PROPOSAL_ALREADY_EXECUTED)

        ;; Check if proposal passed
        (let (
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (quorum-met (>= (* total-votes u10000) (* (var-get governance-token-supply) QUORUM_THRESHOLD)))
            (majority-achieved (> (get votes-for proposal) (get votes-against proposal)))
        )
            (asserts! (and quorum-met majority-achieved) ERR_PROPOSAL_NOT_PASSED)

            ;; Mark proposal as passed and executed
            (map-set proposals proposal-id
                (merge proposal {executed: true, passed: true}))

            ;; Execute based on proposal type
            (if (is-eq (get proposal-type proposal) "treasury")
                (execute-treasury-proposal proposal)
                (if (is-eq (get proposal-type proposal) "upgrade")
                    (execute-upgrade-proposal proposal)
                    (ok true) ;; Parameter changes would be handled here
                )
            )
        )
    )
)

;; Delegate voting power to another address
(define-public (delegate-votes (delegate principal))
    (begin
        (map-set delegated-votes tx-sender delegate)
        (ok true)
    )
)

;; Add funds to treasury
(define-public (add-to-treasury (amount uint))
    (begin
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (ok true)
    )
)

;; read only functions

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get user's governance token balance
(define-read-only (get-balance (user principal))
    (default-to u0 (map-get? governance-tokens user))
)

;; Get user's voting power (including delegated votes)
(define-read-only (get-voting-power (user principal))
    (let (
        (direct-balance (default-to u0 (map-get? governance-tokens user)))
        ;; For simplicity, not implementing full delegation aggregation here
    )
        direct-balance
    )
)

;; Get current treasury balance
(define-read-only (get-treasury-balance)
    (var-get treasury-balance)
)

;; Get total governance token supply
(define-read-only (get-total-supply)
    (var-get governance-token-supply)
)

;; Check if user has voted on a proposal
(define-read-only (has-voted (proposal-id uint) (user principal))
    (is-some (map-get? user-votes {proposal-id: proposal-id, voter: user}))
)

;; Get user's vote on a proposal
(define-read-only (get-user-vote (proposal-id uint) (user principal))
    (map-get? user-votes {proposal-id: proposal-id, voter: user})
)

;; Get current proposal counter
(define-read-only (get-proposal-count)
    (var-get proposal-counter)
)

;; private functions

;; Execute treasury proposal (transfer funds)
(define-private (execute-treasury-proposal (proposal {proposer: principal, title: (string-utf8 100), description: (string-utf8 500), proposal-type: (string-ascii 20), target-contract: (optional principal), function-name: (optional (string-ascii 50)), amount: (optional uint), recipient: (optional principal), start-block: uint, end-block: uint, votes-for: uint, votes-against: uint, executed: bool, passed: bool}))
    (let (
        (amount (unwrap! (get amount proposal) ERR_INVALID_AMOUNT))
        (recipient (unwrap! (get recipient proposal) ERR_UNAUTHORIZED))
    )
        (asserts! (<= amount (var-get treasury-balance)) ERR_INSUFFICIENT_BALANCE)
        (try! (as-contract (stx-transfer? amount tx-sender recipient)))
        (var-set treasury-balance (- (var-get treasury-balance) amount))
        (ok true)
    )
)

;; Execute upgrade proposal (placeholder for future implementation)
(define-private (execute-upgrade-proposal (proposal {proposer: principal, title: (string-utf8 100), description: (string-utf8 500), proposal-type: (string-ascii 20), target-contract: (optional principal), function-name: (optional (string-ascii 50)), amount: (optional uint), recipient: (optional principal), start-block: uint, end-block: uint, votes-for: uint, votes-against: uint, executed: bool, passed: bool}))
    ;; This would handle protocol upgrades in a real implementation
    ;; For now, just return success
    (ok true)
)
