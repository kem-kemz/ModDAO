;; title: ModDAO
;; version: 1.0.0
;; summary: Social network moderation with stake-weighted content policy decisions
;; description: Stake-weighted DAO for community content policy proposals, moderation actions,
;;              and community standards enforcement with slashing for bad actors

;; ==================== TOKEN DEFINITIONS ====================

;; Governance token representing stake weight for moderation decisions
(define-fungible-token mod-token)

;; ==================== CONSTANTS ====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-INITIALIZED (err u101))
(define-constant ERR-NOT-INITIALIZED (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u105))
(define-constant ERR-PROPOSAL-EXPIRED (err u106))
(define-constant ERR-PROPOSAL-NOT-ACTIVE (err u107))
(define-constant ERR-ALREADY-VOTED (err u108))
(define-constant ERR-VOTING-NOT-ENDED (err u109))
(define-constant ERR-PROPOSAL-NOT-PASSED (err u110))
(define-constant ERR-ALREADY-EXECUTED (err u111))
(define-constant ERR-APPEAL-NOT-FOUND (err u112))
(define-constant ERR-APPEAL-EXPIRED (err u113))
(define-constant ERR-ALREADY-APPEALED (err u114))
(define-constant ERR-ZERO-STAKE (err u115))
(define-constant ERR-REPORT-NOT-FOUND (err u116))
(define-constant ERR-ALREADY-REPORTED (err u117))
(define-constant ERR-USER-NOT-FOUND (err u118))
(define-constant ERR-USER-BANNED (err u119))
(define-constant ERR-ALREADY-STAKED (err u120))
(define-constant ERR-CONTENT-NOT-FOUND (err u121))
(define-constant ERR-INVALID-CATEGORY (err u122))
(define-constant ERR-SLASH-AMOUNT-INVALID (err u123))

;; Proposal types
(define-constant PROPOSAL-TYPE-POLICY u1)
(define-constant PROPOSAL-TYPE-STANDARD u2)
(define-constant PROPOSAL-TYPE-MODERATOR u3)
(define-constant PROPOSAL-TYPE-SLASH u4)

;; Proposal / appeal status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PASSED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)

;; Moderation action types
(define-constant ACTION-WARN u1)
(define-constant ACTION-MUTE u2)
(define-constant ACTION-BAN u3)
(define-constant ACTION-REMOVE-CONTENT u4)

;; Content report categories
(define-constant CATEGORY-SPAM u1)
(define-constant CATEGORY-HATE u2)
(define-constant CATEGORY-MISINFORMATION u3)
(define-constant CATEGORY-HARASSMENT u4)
(define-constant CATEGORY-ILLEGAL u5)

;; Voting durations (approx 7 days @ ~10 min/block)
(define-constant POLICY-VOTING-DURATION u1008)
(define-constant APPEAL-VOTING-DURATION u504)

;; Governance thresholds
(define-constant MIN-QUORUM-PERCENT u10)
(define-constant MIN-APPROVAL-PERCENT u51)
(define-constant MIN-STAKE-TO-PROPOSE u100)
(define-constant MIN-STAKE-TO-REPORT u10)

;; Slash percentage for bad actors (10%)
(define-constant SLASH-PERCENT u10)

;; ==================== DATA VARIABLES ====================

;; Contract initialization state
(define-data-var contract-initialized bool false)

;; Contract owner / admin
(define-data-var contract-owner principal tx-sender)

;; Counters
(define-data-var proposal-counter uint u0)
(define-data-var report-counter uint u0)
(define-data-var appeal-counter uint u0)
(define-data-var mod-action-counter uint u0)

;; Total staked supply (for quorum calculations)
(define-data-var total-staked-supply uint u0)

;; ==================== DATA MAPS ====================

;; Staker registry - tracks stake weight per participant
(define-map stakers
    principal
    {
        staked-amount: uint,
        joined-block: uint,
        is-moderator: bool,
        reputation: uint,
        is-banned: bool
    }
)

;; Policy / standard proposals
(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        proposal-type: uint,
        created-at: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        total-votes: uint,
        status: uint,
        executed: bool
    }
)

;; Vote tracking per proposal per voter
(define-map proposal-votes
    { proposal-id: uint, voter: principal }
    {
        vote-amount: uint,
        vote-for: bool,
        voted-at: uint
    }
)

;; Content reports submitted by community members
(define-map content-reports
    uint
    {
        reporter: principal,
        content-id: (string-ascii 100),
        content-owner: principal,
        category: uint,
        description: (string-ascii 300),
        created-at: uint,
        resolved: bool,
        upheld: bool
    }
)

;; Track who already reported a specific content item (prevent duplicate reports)
(define-map content-report-tracker
    { content-id: (string-ascii 100), reporter: principal }
    bool
)

;; Moderation actions issued by moderators or DAO
(define-map mod-actions
    uint
    {
        target: principal,
        action-type: uint,
        reason: (string-ascii 300),
        issued-by: principal,
        issued-at: uint,
        active: bool
    }
)

;; Active bans / mutes per user
(define-map user-status
    principal
    {
        is-muted: bool,
        is-banned: bool,
        warning-count: uint,
        last-action-id: uint
    }
)

;; Appeals against moderation actions
(define-map appeals
    uint
    {
        appellant: principal,
        action-id: uint,
        reason: (string-ascii 300),
        created-at: uint,
        end-block: uint,
        votes-for: uint,
        votes-against: uint,
        status: uint
    }
)

;; Vote tracking per appeal per voter
(define-map appeal-votes
    { appeal-id: uint, voter: principal }
    {
        vote-amount: uint,
        vote-for: bool
    }
)

;; Community standards registry - passed policies stored by ID (proposal-id)
(define-map community-standards
    uint
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        enacted-at: uint,
        active: bool
    }
)

;; ==================== PRIVATE FUNCTIONS ====================

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender (var-get contract-owner))
)

;; Get stake weight for a participant
(define-private (get-stake-weight (account principal))
    (default-to u0 (get staked-amount (map-get? stakers account)))
)

;; Check if an account is a registered moderator
(define-private (is-moderator-check (account principal))
    (default-to false (get is-moderator (map-get? stakers account)))
)

;; Check if account is banned
(define-private (is-banned-check (account principal))
    (default-to false (get is-banned (map-get? stakers account)))
)

;; Calculate percentage helper
(define-private (calculate-percentage (part uint) (total uint))
    (if (is-eq total u0)
        u0
        (/ (* part u100) total)
    )
)

;; Check whether a proposal has met quorum and approval thresholds
(define-private (check-proposal-passed (proposal-id uint))
    (match (map-get? proposals proposal-id)
        proposal
        (let (
            (total-votes (get total-votes proposal))
            (votes-for (get votes-for proposal))
            (quorum-met (>= (calculate-percentage total-votes (var-get total-staked-supply)) MIN-QUORUM-PERCENT))
            (approval-met (>= (calculate-percentage votes-for total-votes) MIN-APPROVAL-PERCENT))
        )
            (and quorum-met approval-met)
        )
        false
    )
)

;; Validate report category
(define-private (valid-category (category uint))
    (or
        (is-eq category CATEGORY-SPAM)
        (or
            (is-eq category CATEGORY-HATE)
            (or
                (is-eq category CATEGORY-MISINFORMATION)
                (or
                    (is-eq category CATEGORY-HARASSMENT)
                    (is-eq category CATEGORY-ILLEGAL)
                )
            )
        )
    )
)

;; ==================== PUBLIC FUNCTIONS ====================

;; --- Initialization ---

;; Initialize the contract with initial moderators and token supply
(define-public (initialize (initial-supply uint) (initial-moderators (list 5 principal)))
    (begin
        (asserts! (not (var-get contract-initialized)) ERR-ALREADY-INITIALIZED)
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> initial-supply u0) ERR-INVALID-AMOUNT)

        ;; Mint governance tokens to contract owner
        (try! (ft-mint? mod-token initial-supply tx-sender))
        (var-set total-staked-supply initial-supply)

        ;; Register owner as initial staker / moderator
        (map-set stakers tx-sender {
            staked-amount: initial-supply,
            joined-block: stacks-block-height,
            is-moderator: true,
            reputation: u100,
            is-banned: false
        })

        ;; Register initial moderators
        (map add-initial-moderator initial-moderators)

        (var-set contract-initialized true)
        (ok true)
    )
)

;; Helper - add an initial moderator during initialization
(define-private (add-initial-moderator (moderator principal))
    (map-set stakers moderator {
        staked-amount: u0,
        joined-block: stacks-block-height,
        is-moderator: true,
        reputation: u100,
        is-banned: false
    })
)

;; --- Staking ---

;; Stake mod-tokens to gain voting power (tokens must already be minted to sender)
(define-public (stake (amount uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (not (is-banned-check tx-sender)) ERR-USER-BANNED)

        (let (
            (current-stake (get-stake-weight tx-sender))
            (current-info (default-to
                { staked-amount: u0, joined-block: stacks-block-height, is-moderator: false, reputation: u50, is-banned: false }
                (map-get? stakers tx-sender)
            ))
        )
            ;; Transfer tokens into contract escrow (burn from sender perspective - tracked by map)
            (try! (ft-transfer? mod-token amount tx-sender (as-contract tx-sender)))

            (map-set stakers tx-sender (merge current-info {
                staked-amount: (+ current-stake amount)
            }))

            (var-set total-staked-supply (+ (var-get total-staked-supply) amount))

            (ok true)
        )
    )
)

;; Unstake mod-tokens (reduces voting power)
(define-public (unstake (amount uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        (let (
            (current-stake (get-stake-weight tx-sender))
            (current-info (unwrap! (map-get? stakers tx-sender) ERR-USER-NOT-FOUND))
        )
            (asserts! (>= current-stake amount) ERR-INSUFFICIENT-BALANCE)

            ;; Return tokens from contract escrow
            (try! (as-contract (ft-transfer? mod-token amount tx-sender tx-sender)))

            (map-set stakers tx-sender (merge current-info {
                staked-amount: (- current-stake amount)
            }))

            (var-set total-staked-supply (- (var-get total-staked-supply) amount))

            (ok true)
        )
    )
)

;; --- Policy & Standards Proposals ---

;; Create a content policy or community standards proposal
(define-public (create-proposal
    (title (string-ascii 100))
    (description (string-ascii 500))
    (proposal-type uint)
)
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (not (is-banned-check tx-sender)) ERR-USER-BANNED)

        (let (
            (proposer-stake (get-stake-weight tx-sender))
            (new-id (+ (var-get proposal-counter) u1))
        )
            ;; Must have minimum stake to propose
            (asserts! (>= proposer-stake MIN-STAKE-TO-PROPOSE) ERR-ZERO-STAKE)

            (map-set proposals new-id {
                proposer: tx-sender,
                title: title,
                description: description,
                proposal-type: proposal-type,
                created-at: stacks-block-height,
                end-block: (+ stacks-block-height POLICY-VOTING-DURATION),
                votes-for: u0,
                votes-against: u0,
                total-votes: u0,
                status: STATUS-ACTIVE,
                executed: false
            })

            (var-set proposal-counter new-id)
            (ok new-id)
        )
    )
)

;; Vote on a policy/standards proposal (stake-weighted)
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (not (is-banned-check tx-sender)) ERR-USER-BANNED)

        (let (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (voter-weight (get-stake-weight tx-sender))
            (existing-vote (map-get? proposal-votes { proposal-id: proposal-id, voter: tx-sender }))
        )
            (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
            (asserts! (<= stacks-block-height (get end-block proposal)) ERR-PROPOSAL-EXPIRED)
            (asserts! (> voter-weight u0) ERR-ZERO-STAKE)
            (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)

            (map-set proposal-votes { proposal-id: proposal-id, voter: tx-sender } {
                vote-amount: voter-weight,
                vote-for: vote-for,
                voted-at: stacks-block-height
            })

            (map-set proposals proposal-id (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) voter-weight)
                    (get votes-for proposal)
                ),
                votes-against: (if vote-for
                    (get votes-against proposal)
                    (+ (get votes-against proposal) voter-weight)
                ),
                total-votes: (+ (get total-votes proposal) voter-weight)
            }))

            (ok true)
        )
    )
)

;; Finalize a proposal after voting period ends
(define-public (finalize-proposal (proposal-id uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)

        (let (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        )
            (asserts! (> stacks-block-height (get end-block proposal)) ERR-VOTING-NOT-ENDED)
            (asserts! (is-eq (get status proposal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)

            (let (
                (passed (check-proposal-passed proposal-id))
                (new-status (if passed STATUS-PASSED STATUS-REJECTED))
            )
                (map-set proposals proposal-id (merge proposal { status: new-status }))

                ;; If a POLICY or STANDARD proposal passed, enact it as a community standard
                (if (and passed
                        (or
                            (is-eq (get proposal-type proposal) PROPOSAL-TYPE-POLICY)
                            (is-eq (get proposal-type proposal) PROPOSAL-TYPE-STANDARD)
                        )
                    )
                    (map-set community-standards proposal-id {
                        title: (get title proposal),
                        description: (get description proposal),
                        enacted-at: stacks-block-height,
                        active: true
                    })
                    true
                )

                (ok new-status)
            )
        )
    )
)

;; Execute an approved proposal (marks it executed on-chain)
(define-public (execute-proposal (proposal-id uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (or (is-owner) (is-moderator-check tx-sender)) ERR-NOT-AUTHORIZED)

        (let (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        )
            (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-PROPOSAL-NOT-PASSED)
            (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)

            (map-set proposals proposal-id (merge proposal {
                status: STATUS-EXECUTED,
                executed: true
            }))

            (ok true)
        )
    )
)

;; --- Content Reporting ---

;; Submit a content report for community review
(define-public (report-content
    (content-id (string-ascii 100))
    (content-owner principal)
    (category uint)
    (description (string-ascii 300))
)
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (not (is-banned-check tx-sender)) ERR-USER-BANNED)
        (asserts! (valid-category category) ERR-INVALID-CATEGORY)

        (let (
            (reporter-stake (get-stake-weight tx-sender))
            (already-reported (default-to false
                (map-get? content-report-tracker { content-id: content-id, reporter: tx-sender })
            ))
            (new-id (+ (var-get report-counter) u1))
        )
            (asserts! (>= reporter-stake MIN-STAKE-TO-REPORT) ERR-ZERO-STAKE)
            (asserts! (not already-reported) ERR-ALREADY-REPORTED)

            (map-set content-reports new-id {
                reporter: tx-sender,
                content-id: content-id,
                content-owner: content-owner,
                category: category,
                description: description,
                created-at: stacks-block-height,
                resolved: false,
                upheld: false
            })

            (map-set content-report-tracker { content-id: content-id, reporter: tx-sender } true)

            (var-set report-counter new-id)
            (ok new-id)
        )
    )
)

;; Resolve a content report (moderator only)
(define-public (resolve-report (report-id uint) (upheld bool))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (or (is-owner) (is-moderator-check tx-sender)) ERR-NOT-AUTHORIZED)

        (let (
            (report (unwrap! (map-get? content-reports report-id) ERR-REPORT-NOT-FOUND))
        )
            (map-set content-reports report-id (merge report {
                resolved: true,
                upheld: upheld
            }))

            (ok true)
        )
    )
)

;; --- Moderation Actions ---

;; Issue a moderation action against a user
(define-public (issue-mod-action
    (target principal)
    (action-type uint)
    (reason (string-ascii 300))
)
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (or (is-owner) (is-moderator-check tx-sender)) ERR-NOT-AUTHORIZED)

        (let (
            (new-id (+ (var-get mod-action-counter) u1))
            (target-info (default-to
                { staked-amount: u0, joined-block: stacks-block-height, is-moderator: false, reputation: u50, is-banned: false }
                (map-get? stakers target)
            ))
            (current-status (default-to
                { is-muted: false, is-banned: false, warning-count: u0, last-action-id: u0 }
                (map-get? user-status target)
            ))
        )
            ;; Record the moderation action
            (map-set mod-actions new-id {
                target: target,
                action-type: action-type,
                reason: reason,
                issued-by: tx-sender,
                issued-at: stacks-block-height,
                active: true
            })

            ;; Update target's user status
            (map-set user-status target (merge current-status {
                is-muted: (or (get is-muted current-status) (is-eq action-type ACTION-MUTE)),
                is-banned: (or (get is-banned current-status) (is-eq action-type ACTION-BAN)),
                warning-count: (if (is-eq action-type ACTION-WARN)
                    (+ (get warning-count current-status) u1)
                    (get warning-count current-status)
                ),
                last-action-id: new-id
            }))

            ;; Sync ban flag in stakers map
            (if (is-eq action-type ACTION-BAN)
                (map-set stakers target (merge target-info { is-banned: true }))
                true
            )

            (var-set mod-action-counter new-id)
            (ok new-id)
        )
    )
)

;; Revoke / reverse a moderation action (moderator or owner only)
(define-public (revoke-mod-action (action-id uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (or (is-owner) (is-moderator-check tx-sender)) ERR-NOT-AUTHORIZED)

        (let (
            (action (unwrap! (map-get? mod-actions action-id) ERR-PROPOSAL-NOT-FOUND))
            (target (get target action))
            (target-info (default-to
                { staked-amount: u0, joined-block: stacks-block-height, is-moderator: false, reputation: u50, is-banned: false }
                (map-get? stakers target)
            ))
            (current-status (default-to
                { is-muted: false, is-banned: false, warning-count: u0, last-action-id: u0 }
                (map-get? user-status target)
            ))
        )
            (map-set mod-actions action-id (merge action { active: false }))

            ;; Lift ban / mute if this was the relevant action type
            (if (is-eq (get action-type action) ACTION-BAN)
                (begin
                    (map-set user-status target (merge current-status { is-banned: false }))
                    (map-set stakers target (merge target-info { is-banned: false }))
                )
                (if (is-eq (get action-type action) ACTION-MUTE)
                    (map-set user-status target (merge current-status { is-muted: false }))
                    true
                )
            )

            (ok true)
        )
    )
)

;; --- Stake Slashing ---

;; Slash a portion of a bad actor's stake (requires DAO slash proposal to be passed)
(define-public (slash-stake (target principal) (slash-proposal-id uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (or (is-owner) (is-moderator-check tx-sender)) ERR-NOT-AUTHORIZED)

        (let (
            (proposal (unwrap! (map-get? proposals slash-proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (target-info (unwrap! (map-get? stakers target) ERR-USER-NOT-FOUND))
            (target-stake (get staked-amount target-info))
            (slash-amount (/ (* target-stake SLASH-PERCENT) u100))
        )
            ;; The slash proposal must be of type SLASH and have been passed
            (asserts! (is-eq (get proposal-type proposal) PROPOSAL-TYPE-SLASH) ERR-NOT-AUTHORIZED)
            (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-PROPOSAL-NOT-PASSED)
            (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)
            (asserts! (> slash-amount u0) ERR-SLASH-AMOUNT-INVALID)

            ;; Burn the slashed tokens (send to contract, effectively locked)
            (try! (as-contract (ft-transfer? mod-token slash-amount tx-sender tx-sender)))

            ;; Reduce target's stake record
            (map-set stakers target (merge target-info {
                staked-amount: (- target-stake slash-amount),
                reputation: (if (> (get reputation target-info) u10)
                    (- (get reputation target-info) u10)
                    u0
                )
            }))

            (var-set total-staked-supply (- (var-get total-staked-supply) slash-amount))

            ;; Mark slash proposal executed
            (map-set proposals slash-proposal-id (merge proposal {
                status: STATUS-EXECUTED,
                executed: true
            }))

            (ok slash-amount)
        )
    )
)

;; --- Appeals ---

;; Appeal a moderation action (stake-weighted community vote decides)
(define-public (appeal-action
    (action-id uint)
    (reason (string-ascii 300))
)
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)

        (let (
            (action (unwrap! (map-get? mod-actions action-id) ERR-PROPOSAL-NOT-FOUND))
            (new-id (+ (var-get appeal-counter) u1))
        )
            ;; Only the affected user may appeal
            (asserts! (is-eq tx-sender (get target action)) ERR-NOT-AUTHORIZED)
            (asserts! (get active action) ERR-ALREADY-EXECUTED)

            (map-set appeals new-id {
                appellant: tx-sender,
                action-id: action-id,
                reason: reason,
                created-at: stacks-block-height,
                end-block: (+ stacks-block-height APPEAL-VOTING-DURATION),
                votes-for: u0,
                votes-against: u0,
                status: STATUS-ACTIVE
            })

            (var-set appeal-counter new-id)
            (ok new-id)
        )
    )
)

;; Vote on an appeal (stake-weighted)
(define-public (vote-on-appeal (appeal-id uint) (support-appellant bool))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (not (is-banned-check tx-sender)) ERR-USER-BANNED)

        (let (
            (appeal (unwrap! (map-get? appeals appeal-id) ERR-APPEAL-NOT-FOUND))
            (voter-weight (get-stake-weight tx-sender))
            (existing-vote (map-get? appeal-votes { appeal-id: appeal-id, voter: tx-sender }))
        )
            (asserts! (is-eq (get status appeal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)
            (asserts! (<= stacks-block-height (get end-block appeal)) ERR-APPEAL-EXPIRED)
            (asserts! (> voter-weight u0) ERR-ZERO-STAKE)
            (asserts! (is-none existing-vote) ERR-ALREADY-VOTED)
            ;; Appellant cannot vote on their own appeal
            (asserts! (not (is-eq tx-sender (get appellant appeal))) ERR-NOT-AUTHORIZED)

            (map-set appeal-votes { appeal-id: appeal-id, voter: tx-sender } {
                vote-amount: voter-weight,
                vote-for: support-appellant
            })

            (map-set appeals appeal-id (merge appeal {
                votes-for: (if support-appellant
                    (+ (get votes-for appeal) voter-weight)
                    (get votes-for appeal)
                ),
                votes-against: (if support-appellant
                    (get votes-against appeal)
                    (+ (get votes-against appeal) voter-weight)
                )
            }))

            (ok true)
        )
    )
)

;; Finalize an appeal - if approved, revoke the original action
(define-public (finalize-appeal (appeal-id uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)

        (let (
            (appeal (unwrap! (map-get? appeals appeal-id) ERR-APPEAL-NOT-FOUND))
        )
            (asserts! (> stacks-block-height (get end-block appeal)) ERR-VOTING-NOT-ENDED)
            (asserts! (is-eq (get status appeal) STATUS-ACTIVE) ERR-PROPOSAL-NOT-ACTIVE)

            (let (
                (total-votes (+ (get votes-for appeal) (get votes-against appeal)))
                (quorum-met (>= (calculate-percentage total-votes (var-get total-staked-supply)) MIN-QUORUM-PERCENT))
                (approval-met (>= (calculate-percentage (get votes-for appeal) total-votes) MIN-APPROVAL-PERCENT))
                (appeal-passed (and quorum-met approval-met))
                (new-status (if appeal-passed STATUS-PASSED STATUS-REJECTED))
            )
                (map-set appeals appeal-id (merge appeal { status: new-status }))

                ;; If appeal passed, auto-revoke the original moderation action
                (if appeal-passed
                    (match (map-get? mod-actions (get action-id appeal))
                        action
                        (let (
                            (target (get target action))
                            (target-info (default-to
                                { staked-amount: u0, joined-block: stacks-block-height, is-moderator: false, reputation: u50, is-banned: false }
                                (map-get? stakers target)
                            ))
                            (current-status (default-to
                                { is-muted: false, is-banned: false, warning-count: u0, last-action-id: u0 }
                                (map-get? user-status target)
                            ))
                        )
                            (map-set mod-actions (get action-id appeal) (merge action { active: false }))
                            (if (is-eq (get action-type action) ACTION-BAN)
                                (begin
                                    (map-set user-status target (merge current-status { is-banned: false }))
                                    (map-set stakers target (merge target-info { is-banned: false }))
                                )
                                (if (is-eq (get action-type action) ACTION-MUTE)
                                    (map-set user-status target (merge current-status { is-muted: false }))
                                    true
                                )
                            )
                        )
                        true
                    )
                    true
                )

                (ok new-status)
            )
        )
    )
)

;; --- Moderator Management ---

;; Grant moderator role via DAO vote (MODERATOR proposal type must have passed)
(define-public (grant-moderator (candidate principal) (proposal-id uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (or (is-owner) (is-moderator-check tx-sender)) ERR-NOT-AUTHORIZED)

        (let (
            (proposal (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
            (candidate-info (default-to
                { staked-amount: u0, joined-block: stacks-block-height, is-moderator: false, reputation: u50, is-banned: false }
                (map-get? stakers candidate)
            ))
        )
            (asserts! (is-eq (get proposal-type proposal) PROPOSAL-TYPE-MODERATOR) ERR-NOT-AUTHORIZED)
            (asserts! (is-eq (get status proposal) STATUS-PASSED) ERR-PROPOSAL-NOT-PASSED)
            (asserts! (not (get executed proposal)) ERR-ALREADY-EXECUTED)
            (asserts! (not (get is-banned candidate-info)) ERR-USER-BANNED)

            (map-set stakers candidate (merge candidate-info { is-moderator: true }))

            (map-set proposals proposal-id (merge proposal {
                status: STATUS-EXECUTED,
                executed: true
            }))

            (ok true)
        )
    )
)

;; Revoke moderator role (owner only)
(define-public (revoke-moderator (moderator principal))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)

        (let (
            (mod-info (unwrap! (map-get? stakers moderator) ERR-USER-NOT-FOUND))
        )
            (map-set stakers moderator (merge mod-info { is-moderator: false }))
            (ok true)
        )
    )
)

;; Deactivate a community standard (owner or moderator)
(define-public (deactivate-standard (standard-id uint))
    (begin
        (asserts! (var-get contract-initialized) ERR-NOT-INITIALIZED)
        (asserts! (or (is-owner) (is-moderator-check tx-sender)) ERR-NOT-AUTHORIZED)

        (let (
            (standard (unwrap! (map-get? community-standards standard-id) ERR-CONTENT-NOT-FOUND))
        )
            (map-set community-standards standard-id (merge standard { active: false }))
            (ok true)
        )
    )
)

;; Transfer contract ownership
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-owner) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)

;; ==================== READ-ONLY FUNCTIONS ====================

;; Get overall contract info
(define-read-only (get-contract-info)
    {
        initialized: (var-get contract-initialized),
        owner: (var-get contract-owner),
        total-staked: (var-get total-staked-supply),
        proposal-count: (var-get proposal-counter),
        report-count: (var-get report-counter),
        appeal-count: (var-get appeal-counter),
        mod-action-count: (var-get mod-action-counter)
    }
)

;; Get staker / participant info
(define-read-only (get-staker (account principal))
    (map-get? stakers account)
)

;; Get stake weight for a participant
(define-read-only (get-stake (account principal))
    (get-stake-weight account)
)

;; Get token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance mod-token account))
)

;; Get total token supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply mod-token))
)

;; Get proposal details
(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

;; Get a specific vote on a proposal
(define-read-only (get-proposal-vote (proposal-id uint) (voter principal))
    (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

;; Get content report details
(define-read-only (get-report (report-id uint))
    (map-get? content-reports report-id)
)

;; Get moderation action details
(define-read-only (get-mod-action (action-id uint))
    (map-get? mod-actions action-id)
)

;; Get user moderation status
(define-read-only (get-user-status (account principal))
    (map-get? user-status account)
)

;; Get appeal details
(define-read-only (get-appeal (appeal-id uint))
    (map-get? appeals appeal-id)
)

;; Get a specific appeal vote
(define-read-only (get-appeal-vote (appeal-id uint) (voter principal))
    (map-get? appeal-votes { appeal-id: appeal-id, voter: voter })
)

;; Get a community standard by its enacting proposal ID
(define-read-only (get-community-standard (standard-id uint))
    (map-get? community-standards standard-id)
)

;; Check if a user is a moderator
(define-read-only (is-moderator (account principal))
    (is-moderator-check account)
)

;; Check if a proposal would currently pass
(define-read-only (would-proposal-pass (proposal-id uint))
    (check-proposal-passed proposal-id)
)

;; Get current block height
(define-read-only (get-current-block)
    stacks-block-height
)
