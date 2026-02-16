;; GuidelineProtocol
;; Institutional regulation voting platform enabling transparent guideline adoption
;; and determination implementation through stakeholder participation and escrow mechanics

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-voting-closed (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-invalid-amount (err u108))
(define-constant err-voting-active (err u109))
(define-constant err-not-approved (err u110))

;; Data Variables
(define-data-var guideline-nonce uint u0)
(define-data-var min-voting-period uint u144) ;; ~1 day in blocks (assuming ~10 min blocks)
(define-data-var min-approval-threshold uint u5000) ;; 50% in basis points (100 = 1%)

;; Guideline Status
(define-constant status-proposed u1)
(define-constant status-voting u2)
(define-constant status-approved u3)
(define-constant status-rejected u4)
(define-constant status-implemented u5)

;; Data Maps
(define-map guidelines
    uint
    {
        proposer: principal,
        title: (string-ascii 256),
        description: (string-utf8 1024),
        status: uint,
        created-at: uint,
        voting-start: uint,
        voting-end: uint,
        yes-votes: uint,
        no-votes: uint,
        escrow-amount: uint,
        implementation-deadline: uint
    }
)

(define-map stakeholder-registry principal bool)

(define-map votes
    {guideline-id: uint, voter: principal}
    {vote: bool, weight: uint, voted-at: uint}
)

(define-map guideline-escrow
    uint
    {total-locked: uint, released: bool}
)

;; Stakeholder Management

(define-public (register-stakeholder (stakeholder principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set stakeholder-registry stakeholder true))
    )
)

(define-public (remove-stakeholder (stakeholder principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-delete stakeholder-registry stakeholder))
    )
)

(define-read-only (is-stakeholder (account principal))
    (default-to false (map-get? stakeholder-registry account))
)

;; Guideline Proposal

(define-public (propose-guideline
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (voting-duration uint)
    (escrow-amount uint)
    (implementation-deadline uint))
    (let
        (
            (guideline-id (+ (var-get guideline-nonce) u1))
            (current-block stacks-block-height)
        )
        (asserts! (is-stakeholder tx-sender) err-unauthorized)
        (asserts! (>= voting-duration (var-get min-voting-period)) err-invalid-amount)
        (asserts! (> escrow-amount u0) err-invalid-amount)

        ;; Transfer escrow to contract
        (try! (stx-transfer? escrow-amount tx-sender (as-contract tx-sender)))

        ;; Create guideline
        (map-set guidelines guideline-id {
            proposer: tx-sender,
            title: title,
            description: description,
            status: status-proposed,
            created-at: current-block,
            voting-start: u0,
            voting-end: u0,
            yes-votes: u0,
            no-votes: u0,
            escrow-amount: escrow-amount,
            implementation-deadline: implementation-deadline
        })

        ;; Initialize escrow tracking
        (map-set guideline-escrow guideline-id {
            total-locked: escrow-amount,
            released: false
        })

        (var-set guideline-nonce guideline-id)
        (ok guideline-id)
    )
)

;; Start Voting

(define-public (start-voting (guideline-id uint) (voting-duration uint))
    (let
        (
            (guideline (unwrap! (map-get? guidelines guideline-id) err-not-found))
            (current-block stacks-block-height)
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get status guideline) status-proposed) err-invalid-status)
        (asserts! (>= voting-duration (var-get min-voting-period)) err-invalid-amount)

        (ok (map-set guidelines guideline-id
            (merge guideline {
                status: status-voting,
                voting-start: current-block,
                voting-end: (+ current-block voting-duration)
            })
        ))
    )
)

;; Cast Vote

(define-public (cast-vote (guideline-id uint) (vote-yes bool) (vote-weight uint))
    (let
        (
            (guideline (unwrap! (map-get? guidelines guideline-id) err-not-found))
            (current-block stacks-block-height)
            (vote-key {guideline-id: guideline-id, voter: tx-sender})
        )
        (asserts! (is-stakeholder tx-sender) err-unauthorized)
        (asserts! (is-eq (get status guideline) status-voting) err-voting-closed)
        (asserts! (<= current-block (get voting-end guideline)) err-voting-closed)
        (asserts! (is-none (map-get? votes vote-key)) err-already-voted)
        (asserts! (> vote-weight u0) err-invalid-amount)

        ;; Record vote
        (map-set votes vote-key {
            vote: vote-yes,
            weight: vote-weight,
            voted-at: current-block
        })

        ;; Update vote tallies
        (ok (map-set guidelines guideline-id
            (merge guideline {
                yes-votes: (if vote-yes
                    (+ (get yes-votes guideline) vote-weight)
                    (get yes-votes guideline)),
                no-votes: (if vote-yes
                    (get no-votes guideline)
                    (+ (get no-votes guideline) vote-weight))
            })
        ))
    )
)

;; Finalize Voting

(define-public (finalize-voting (guideline-id uint))
    (let
        (
            (guideline (unwrap! (map-get? guidelines guideline-id) err-not-found))
            (current-block stacks-block-height)
            (total-votes (+ (get yes-votes guideline) (get no-votes guideline)))
            (approval-rate (if (> total-votes u0)
                (/ (* (get yes-votes guideline) u10000) total-votes)
                u0))
            (is-approved (>= approval-rate (var-get min-approval-threshold)))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get status guideline) status-voting) err-invalid-status)
        (asserts! (> current-block (get voting-end guideline)) err-voting-active)

        (ok (map-set guidelines guideline-id
            (merge guideline {
                status: (if is-approved status-approved status-rejected)
            })
        ))
    )
)

;; Implement Guideline

(define-public (implement-guideline (guideline-id uint))
    (let
        (
            (guideline (unwrap! (map-get? guidelines guideline-id) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get status guideline) status-approved) err-not-approved)

        (ok (map-set guidelines guideline-id
            (merge guideline {
                status: status-implemented
            })
        ))
    )
)

;; Release Escrow

(define-public (release-escrow (guideline-id uint))
    (let
        (
            (guideline (unwrap! (map-get? guidelines guideline-id) err-not-found))
            (escrow (unwrap! (map-get? guideline-escrow guideline-id) err-not-found))
            (current-block stacks-block-height)
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-eq (get status guideline) status-implemented) err-invalid-status)
        (asserts! (is-eq (get released escrow) false) err-invalid-status)

        ;; Transfer escrow back to proposer
        (try! (as-contract (stx-transfer? (get escrow-amount guideline) tx-sender (get proposer guideline))))

        ;; Mark as released
        (map-set guideline-escrow guideline-id
            (merge escrow {released: true}))

        (ok true)
    )
)

;; Read-only Functions

(define-read-only (get-guideline (guideline-id uint))
    (ok (map-get? guidelines guideline-id))
)

(define-read-only (get-vote (guideline-id uint) (voter principal))
    (ok (map-get? votes {guideline-id: guideline-id, voter: voter}))
)

(define-read-only (get-guideline-count)
    (ok (var-get guideline-nonce))
)

(define-read-only (get-escrow-status (guideline-id uint))
    (ok (map-get? guideline-escrow guideline-id))
)

(define-read-only (get-voting-result (guideline-id uint))
    (let
        (
            (guideline (unwrap! (map-get? guidelines guideline-id) err-not-found))
            (total-votes (+ (get yes-votes guideline) (get no-votes guideline)))
            (approval-rate (if (> total-votes u0)
                (/ (* (get yes-votes guideline) u10000) total-votes)
                u0))
        )
        (ok {
            yes-votes: (get yes-votes guideline),
            no-votes: (get no-votes guideline),
            total-votes: total-votes,
            approval-rate: approval-rate,
            status: (get status guideline)
        })
    )
)

;; Admin Functions

(define-public (set-min-voting-period (new-period uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set min-voting-period new-period))
    )
)

(define-public (set-min-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-threshold u10000) err-invalid-amount)
        (ok (var-set min-approval-threshold new-threshold))
    )
)

(define-read-only (get-min-voting-period)
    (ok (var-get min-voting-period))
)

(define-read-only (get-min-approval-threshold)
    (ok (var-get min-approval-threshold))
)
