;; title: EcoGrants
;; version: 1.0.0
;; summary: Environmental grant allocation protocol
;; description: A decentralized grant allocation system for eco-project financing
;;              with multi-stage proposal review, impact measurement oracles,
;;              and transparent fund disbursement mechanics.

;; ============================================
;; TRAITS
;; ============================================

;; ============================================
;; CONSTANTS
;; ============================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STAGE (err u102))
(define-constant ERR-ALREADY-VOTED (err u103))
(define-constant ERR-VOTING-CLOSED (err u104))
(define-constant ERR-INSUFFICIENT-FUNDS (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-MILESTONE-NOT-FOUND (err u107))
(define-constant ERR-ORACLE-NOT-AUTHORIZED (err u108))
(define-constant ERR-MILESTONE-NOT-VERIFIED (err u109))
(define-constant ERR-ALREADY-DISBURSED (err u110))
(define-constant ERR-REVIEWER-NOT-FOUND (err u111))
(define-constant ERR-ALREADY-REVIEWER (err u112))
(define-constant ERR-PROPOSAL-EXISTS (err u113))

;; Proposal stages
(define-constant STAGE-DRAFT u0)
(define-constant STAGE-REVIEW u1)
(define-constant STAGE-VOTING u2)
(define-constant STAGE-APPROVED u3)
(define-constant STAGE-REJECTED u4)
(define-constant STAGE-COMPLETED u5)

;; Voting thresholds
(define-constant MIN-APPROVAL-VOTES u3)
(define-constant VOTING-PERIOD u144) ;; ~1 day in blocks

;; ============================================
;; DATA VARIABLES
;; ============================================

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Proposal counter
(define-data-var proposal-counter uint u0)

;; Treasury balance tracking
(define-data-var treasury-balance uint u0)

;; ============================================
;; DATA MAPS
;; ============================================

;; Proposal storage
(define-map proposals
    { proposal-id: uint }
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        funding-amount: uint,
        stage: uint,
        created-at: uint,
        voting-ends-at: uint,
        total-milestones: uint,
        completed-milestones: uint,
        disbursed-amount: uint,
        approval-votes: uint,
        rejection-votes: uint
    }
)

;; Milestones for each proposal
(define-map milestones
    { proposal-id: uint, milestone-id: uint }
    {
        description: (string-ascii 200),
        amount: uint,
        verified: bool,
        disbursed: bool,
        impact-score: uint,
        verified-by: (optional principal)
    }
)

;; Reviewer registry
(define-map reviewers
    { reviewer: principal }
    {
        is-active: bool,
        reviews-completed: uint,
        added-at: uint
    }
)

;; Oracle registry for impact measurement
(define-map oracles
    { oracle: principal }
    {
        is-active: bool,
        verifications-completed: uint,
        added-at: uint
    }
)

;; Track votes per proposal per voter
(define-map proposal-votes
    { proposal-id: uint, voter: principal }
    { voted: bool, approved: bool }
)

;; ============================================
;; PRIVATE FUNCTIONS
;; ============================================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Check if caller is an active reviewer
(define-private (is-reviewer (account principal))
    (match (map-get? reviewers { reviewer: account })
        reviewer-data (get is-active reviewer-data)
        false
    )
)

;; Check if caller is an active oracle
(define-private (is-oracle (account principal))
    (match (map-get? oracles { oracle: account })
        oracle-data (get is-active oracle-data)
        false
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - ADMIN
;; ============================================

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; Add a reviewer
(define-public (add-reviewer (reviewer principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? reviewers { reviewer: reviewer })) ERR-ALREADY-REVIEWER)
        (map-set reviewers
            { reviewer: reviewer }
            {
                is-active: true,
                reviews-completed: u0,
                added-at: stacks-block-height
            }
        )
        (ok true)
    )
)

;; Remove a reviewer
(define-public (remove-reviewer (reviewer principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? reviewers { reviewer: reviewer })) ERR-REVIEWER-NOT-FOUND)
        (map-delete reviewers { reviewer: reviewer })
        (ok true)
    )
)

;; Add an oracle
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-set oracles
            { oracle: oracle }
            {
                is-active: true,
                verifications-completed: u0,
                added-at: stacks-block-height
            }
        )
        (ok true)
    )
)

;; Remove an oracle
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (map-delete oracles { oracle: oracle })
        (ok true)
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - TREASURY
;; ============================================

;; Deposit funds to treasury
(define-public (deposit-to-treasury (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (var-set treasury-balance (+ (var-get treasury-balance) amount))
        (ok true)
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - PROPOSALS
;; ============================================

;; Create a new proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (funding-amount uint)
    (total-milestones uint)
)
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
        )
        (asserts! (> funding-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> total-milestones u0) ERR-INVALID-AMOUNT)

        (map-set proposals
            { proposal-id: proposal-id }
            {
                creator: tx-sender,
                title: title,
                description: description,
                funding-amount: funding-amount,
                stage: STAGE-DRAFT,
                created-at: stacks-block-height,
                voting-ends-at: u0,
                total-milestones: total-milestones,
                completed-milestones: u0,
                disbursed-amount: u0,
                approval-votes: u0,
                rejection-votes: u0
            }
        )
        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Add milestone to proposal (only by proposal creator, during draft stage)
(define-public (add-milestone
    (proposal-id uint)
    (milestone-id uint)
    (description (string-ascii 200))
    (amount uint)
)
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
        )
        (asserts! (is-eq (get creator proposal) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get stage proposal) STAGE-DRAFT) ERR-INVALID-STAGE)
        (asserts! (<= milestone-id (get total-milestones proposal)) ERR-INVALID-AMOUNT)

        (map-set milestones
            { proposal-id: proposal-id, milestone-id: milestone-id }
            {
                description: description,
                amount: amount,
                verified: false,
                disbursed: false,
                impact-score: u0,
                verified-by: none
            }
        )
        (ok true)
    )
)

;; Submit proposal for review
(define-public (submit-for-review (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
        )
        (asserts! (is-eq (get creator proposal) tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get stage proposal) STAGE-DRAFT) ERR-INVALID-STAGE)

        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { stage: STAGE-REVIEW })
        )
        (ok true)
    )
)

;; Reviewer advances proposal to voting stage
(define-public (advance-to-voting (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
        )
        (asserts! (is-reviewer tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get stage proposal) STAGE-REVIEW) ERR-INVALID-STAGE)

        ;; Update reviewer stats
        (match (map-get? reviewers { reviewer: tx-sender })
            reviewer-data
            (map-set reviewers
                { reviewer: tx-sender }
                (merge reviewer-data { reviews-completed: (+ (get reviews-completed reviewer-data) u1) })
            )
            false
        )

        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal {
                stage: STAGE-VOTING,
                voting-ends-at: (+ stacks-block-height VOTING-PERIOD)
            })
        )
        (ok true)
    )
)

;; Vote on a proposal
(define-public (vote-on-proposal (proposal-id uint) (approve bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
        )
        (asserts! (is-reviewer tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get stage proposal) STAGE-VOTING) ERR-INVALID-STAGE)
        (asserts! (<= stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-CLOSED)
        (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: tx-sender })) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set proposal-votes
            { proposal-id: proposal-id, voter: tx-sender }
            { voted: true, approved: approve }
        )

        ;; Update vote counts
        (if approve
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal { approval-votes: (+ (get approval-votes proposal) u1) })
            )
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal { rejection-votes: (+ (get rejection-votes proposal) u1) })
            )
        )
        (ok true)
    )
)

;; Finalize voting and determine outcome
(define-public (finalize-voting (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
        )
        (asserts! (is-eq (get stage proposal) STAGE-VOTING) ERR-INVALID-STAGE)
        (asserts! (> stacks-block-height (get voting-ends-at proposal)) ERR-VOTING-CLOSED)

        (if (and
                (>= (get approval-votes proposal) MIN-APPROVAL-VOTES)
                (> (get approval-votes proposal) (get rejection-votes proposal))
            )
            ;; Approved
            (begin
                (asserts! (>= (var-get treasury-balance) (get funding-amount proposal)) ERR-INSUFFICIENT-FUNDS)
                (map-set proposals
                    { proposal-id: proposal-id }
                    (merge proposal { stage: STAGE-APPROVED })
                )
                (ok true)
            )
            ;; Rejected
            (begin
                (map-set proposals
                    { proposal-id: proposal-id }
                    (merge proposal { stage: STAGE-REJECTED })
                )
                (ok true)
            )
        )
    )
)

;; ============================================
;; PUBLIC FUNCTIONS - IMPACT MEASUREMENT & DISBURSEMENT
;; ============================================

;; Oracle verifies milestone completion with impact score
(define-public (verify-milestone
    (proposal-id uint)
    (milestone-id uint)
    (impact-score uint)
)
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
            (milestone (unwrap! (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id }) ERR-MILESTONE-NOT-FOUND))
        )
        (asserts! (is-oracle tx-sender) ERR-ORACLE-NOT-AUTHORIZED)
        (asserts! (is-eq (get stage proposal) STAGE-APPROVED) ERR-INVALID-STAGE)
        (asserts! (not (get verified milestone)) ERR-ALREADY-DISBURSED)
        (asserts! (<= impact-score u100) ERR-INVALID-AMOUNT)

        ;; Update oracle stats
        (match (map-get? oracles { oracle: tx-sender })
            oracle-data
            (map-set oracles
                { oracle: tx-sender }
                (merge oracle-data { verifications-completed: (+ (get verifications-completed oracle-data) u1) })
            )
            false
        )

        ;; Mark milestone as verified
        (map-set milestones
            { proposal-id: proposal-id, milestone-id: milestone-id }
            (merge milestone {
                verified: true,
                impact-score: impact-score,
                verified-by: (some tx-sender)
            })
        )

        ;; Update proposal completed milestones count
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { completed-milestones: (+ (get completed-milestones proposal) u1) })
        )

        (ok true)
    )
)

;; Disburse funds for a verified milestone
(define-public (disburse-milestone-funds (proposal-id uint) (milestone-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) ERR-PROPOSAL-NOT-FOUND))
            (milestone (unwrap! (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id }) ERR-MILESTONE-NOT-FOUND))
            (creator (get creator proposal))
            (amount (get amount milestone))
        )
        (asserts! (is-eq (get stage proposal) STAGE-APPROVED) ERR-INVALID-STAGE)
        (asserts! (get verified milestone) ERR-MILESTONE-NOT-VERIFIED)
        (asserts! (not (get disbursed milestone)) ERR-ALREADY-DISBURSED)
        (asserts! (>= (var-get treasury-balance) amount) ERR-INSUFFICIENT-FUNDS)

        ;; Transfer funds to project creator
        (try! (as-contract (stx-transfer? amount tx-sender creator)))

        ;; Update treasury balance
        (var-set treasury-balance (- (var-get treasury-balance) amount))

        ;; Mark milestone as disbursed
        (map-set milestones
            { proposal-id: proposal-id, milestone-id: milestone-id }
            (merge milestone { disbursed: true })
        )

        ;; Update proposal disbursed amount
        (map-set proposals
            { proposal-id: proposal-id }
            (merge proposal { disbursed-amount: (+ (get disbursed-amount proposal) amount) })
        )

        ;; Check if all milestones completed
        (if (is-eq (+ (get completed-milestones proposal) u1) (get total-milestones proposal))
            (map-set proposals
                { proposal-id: proposal-id }
                (merge proposal {
                    stage: STAGE-COMPLETED,
                    disbursed-amount: (+ (get disbursed-amount proposal) amount)
                })
            )
            true
        )

        (ok amount)
    )
)

;; ============================================
;; READ-ONLY FUNCTIONS
;; ============================================

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals { proposal-id: proposal-id })
)

;; Get milestone details
(define-read-only (get-milestone (proposal-id uint) (milestone-id uint))
    (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id })
)

;; Get reviewer info
(define-read-only (get-reviewer (reviewer principal))
    (map-get? reviewers { reviewer: reviewer })
)

;; Get oracle info
(define-read-only (get-oracle (oracle principal))
    (map-get? oracles { oracle: oracle })
)

;; Get vote info
(define-read-only (get-vote (proposal-id uint) (voter principal))
    (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (var-get treasury-balance)
)

;; Get total proposals
(define-read-only (get-total-proposals)
    (var-get proposal-counter)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (var-get contract-owner)
)

;; Check if account is a reviewer
(define-read-only (check-is-reviewer (account principal))
    (is-reviewer account)
)

;; Check if account is an oracle
(define-read-only (check-is-oracle (account principal))
    (is-oracle account)
)

;; Get proposal stage name
(define-read-only (get-stage-name (stage uint))
    (if (is-eq stage STAGE-DRAFT)
        "draft"
        (if (is-eq stage STAGE-REVIEW)
            "review"
            (if (is-eq stage STAGE-VOTING)
                "voting"
                (if (is-eq stage STAGE-APPROVED)
                    "approved"
                    (if (is-eq stage STAGE-REJECTED)
                        "rejected"
                        (if (is-eq stage STAGE-COMPLETED)
                            "completed"
                            "unknown"
                        )
                    )
                )
            )
        )
    )
)
