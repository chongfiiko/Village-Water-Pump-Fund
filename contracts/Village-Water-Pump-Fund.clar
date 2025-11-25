(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_ALREADY_EXISTS (err u101))
(define-constant ERR_NOT_FOUND (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_CAMPAIGN_ENDED (err u104))
(define-constant ERR_CAMPAIGN_ACTIVE (err u105))
(define-constant ERR_INVALID_AMOUNT (err u106))
(define-constant ERR_MILESTONE_NOT_REACHED (err u107))
(define-constant ERR_ALREADY_WITHDRAWN (err u108))

(define-data-var campaign-counter uint u0)

(define-map campaigns
    uint
    {
        village-name: (string-ascii 50),
        description: (string-ascii 200),
        target-amount: uint,
        raised-amount: uint,
        end-block: uint,
        recipient: principal,
        is-active: bool,
        withdrawn: bool,
        created-by: principal,
    }
)

(define-map donations
    {
        campaign-id: uint,
        donor: principal,
    }
    {
        amount: uint,
        block-donated: uint,
    }
)

(define-map donor-totals
    {
        campaign-id: uint,
        donor: principal,
    }
    uint
)

(define-map milestones
    {
        campaign-id: uint,
        milestone: uint,
    }
    {
        description: (string-ascii 100),
        amount: uint,
        completed: bool,
        withdrawn: bool,
    }
)

(define-map village-reputation
    (string-ascii 50)
    {
        total-campaigns: uint,
        successful-campaigns: uint,
        total-raised: uint,
    }
)

(define-read-only (get-campaign (campaign-id uint))
    (map-get? campaigns campaign-id)
)

(define-read-only (get-donation
        (campaign-id uint)
        (donor principal)
    )
    (map-get? donations {
        campaign-id: campaign-id,
        donor: donor,
    })
)

(define-read-only (get-donor-total
        (campaign-id uint)
        (donor principal)
    )
    (default-to u0
        (map-get? donor-totals {
            campaign-id: campaign-id,
            donor: donor,
        })
    )
)

(define-read-only (get-milestone
        (campaign-id uint)
        (milestone uint)
    )
    (map-get? milestones {
        campaign-id: campaign-id,
        milestone: milestone,
    })
)

(define-read-only (get-village-reputation (village-name (string-ascii 50)))
    (default-to {
        total-campaigns: u0,
        successful-campaigns: u0,
        total-raised: u0,
    }
        (map-get? village-reputation village-name)
    )
)

(define-read-only (get-campaign-counter)
    (var-get campaign-counter)
)

(define-read-only (is-campaign-successful (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign (>= (get raised-amount campaign) (get target-amount campaign))
        false
    )
)

(define-read-only (is-campaign-ended (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign (>= stacks-block-height (get end-block campaign))
        true
    )
)

(define-read-only (calculate-refund-amount
        (campaign-id uint)
        (donor principal)
    )
    (let (
            (campaign (unwrap! (map-get? campaigns campaign-id) u0))
            (donor-amount (get-donor-total campaign-id donor))
        )
        (if (and
                (is-campaign-ended campaign-id)
                (not (is-campaign-successful campaign-id))
                (> donor-amount u0)
            )
            donor-amount
            u0
        )
    )
)

(define-public (create-campaign
        (village-name (string-ascii 50))
        (description (string-ascii 200))
        (target-amount uint)
        (duration-blocks uint)
        (recipient principal)
    )
    (let (
            (campaign-id (+ (var-get campaign-counter) u1))
            (end-block (+ stacks-block-height duration-blocks))
        )
        (asserts! (> target-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (> duration-blocks u0) ERR_INVALID_AMOUNT)

        (var-set campaign-counter campaign-id)

        (map-set campaigns campaign-id {
            village-name: village-name,
            description: description,
            target-amount: target-amount,
            raised-amount: u0,
            end-block: end-block,
            recipient: recipient,
            is-active: true,
            withdrawn: false,
            created-by: tx-sender,
        })

        (let ((village-stats (get-village-reputation village-name)))
            (map-set village-reputation village-name {
                total-campaigns: (+ (get total-campaigns village-stats) u1),
                successful-campaigns: (get successful-campaigns village-stats),
                total-raised: (get total-raised village-stats),
            })
        )

        (ok campaign-id)
    )
)

(define-public (donate
        (campaign-id uint)
        (amount uint)
    )
    (let (
            (campaign (unwrap! (map-get? campaigns campaign-id) ERR_NOT_FOUND))
            (current-total (get-donor-total campaign-id tx-sender))
        )
        (asserts! (get is-active campaign) ERR_CAMPAIGN_ENDED)
        (asserts! (< stacks-block-height (get end-block campaign))
            ERR_CAMPAIGN_ENDED
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)

        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        (map-set campaigns campaign-id
            (merge campaign { raised-amount: (+ (get raised-amount campaign) amount) })
        )

        (map-set donations {
            campaign-id: campaign-id,
            donor: tx-sender,
        } {
            amount: amount,
            block-donated: stacks-block-height,
        })

        (map-set donor-totals {
            campaign-id: campaign-id,
            donor: tx-sender,
        }
            (+ current-total amount)
        )

        (ok true)
    )
)

(define-public (withdraw-funds (campaign-id uint))
    (let ((campaign (unwrap! (map-get? campaigns campaign-id) ERR_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get recipient campaign)) ERR_NOT_AUTHORIZED)
        (asserts! (is-campaign-successful campaign-id) ERR_MILESTONE_NOT_REACHED)
        (asserts! (not (get withdrawn campaign)) ERR_ALREADY_WITHDRAWN)

        (try! (as-contract (stx-transfer? (get raised-amount campaign) tx-sender
            (get recipient campaign)
        )))

        (map-set campaigns campaign-id
            (merge campaign {
                withdrawn: true,
                is-active: false,
            })
        )

        (let (
                (village-stats (get-village-reputation (get village-name campaign)))
                (village-name (get village-name campaign))
            )
            (map-set village-reputation village-name {
                total-campaigns: (get total-campaigns village-stats),
                successful-campaigns: (+ (get successful-campaigns village-stats) u1),
                total-raised: (+ (get total-raised village-stats) (get raised-amount campaign)),
            })
        )

        (ok true)
    )
)

(define-public (request-refund (campaign-id uint))
    (let (
            (campaign (unwrap! (map-get? campaigns campaign-id) ERR_NOT_FOUND))
            (refund-amount (calculate-refund-amount campaign-id tx-sender))
            (current-total (get-donor-total campaign-id tx-sender))
        )
        (asserts! (is-campaign-ended campaign-id) ERR_CAMPAIGN_ACTIVE)
        (asserts! (not (is-campaign-successful campaign-id))
            ERR_MILESTONE_NOT_REACHED
        )
        (asserts! (> refund-amount u0) ERR_INSUFFICIENT_FUNDS)

        (try! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)))

        (map-delete donor-totals {
            campaign-id: campaign-id,
            donor: tx-sender,
        })
        (map-delete donations {
            campaign-id: campaign-id,
            donor: tx-sender,
        })

        (map-set campaigns campaign-id
            (merge campaign { raised-amount: (- (get raised-amount campaign) refund-amount) })
        )

        (ok refund-amount)
    )
)

(define-public (create-milestone
        (campaign-id uint)
        (milestone uint)
        (description (string-ascii 100))
        (amount uint)
    )
    (let ((campaign (unwrap! (map-get? campaigns campaign-id) ERR_NOT_FOUND)))
        (asserts! (is-eq tx-sender (get created-by campaign)) ERR_NOT_AUTHORIZED)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= amount (get target-amount campaign)) ERR_INVALID_AMOUNT)

        (asserts!
            (is-none (map-get? milestones {
                campaign-id: campaign-id,
                milestone: milestone,
            }))
            ERR_ALREADY_EXISTS
        )

        (map-set milestones {
            campaign-id: campaign-id,
            milestone: milestone,
        } {
            description: description,
            amount: amount,
            completed: false,
            withdrawn: false,
        })

        (ok true)
    )
)

(define-public (complete-milestone
        (campaign-id uint)
        (milestone uint)
    )
    (let (
            (campaign (unwrap! (map-get? campaigns campaign-id) ERR_NOT_FOUND))
            (milestone-data (unwrap!
                (map-get? milestones {
                    campaign-id: campaign-id,
                    milestone: milestone,
                })
                ERR_NOT_FOUND
            ))
        )
        (asserts! (is-eq tx-sender (get created-by campaign)) ERR_NOT_AUTHORIZED)
        (asserts! (>= (get raised-amount campaign) (get amount milestone-data))
            ERR_MILESTONE_NOT_REACHED
        )
        (asserts! (not (get completed milestone-data)) ERR_ALREADY_EXISTS)

        (map-set milestones {
            campaign-id: campaign-id,
            milestone: milestone,
        }
            (merge milestone-data { completed: true })
        )

        (ok true)
    )
)

(define-public (withdraw-milestone
        (campaign-id uint)
        (milestone uint)
    )
    (let (
            (campaign (unwrap! (map-get? campaigns campaign-id) ERR_NOT_FOUND))
            (milestone-data (unwrap!
                (map-get? milestones {
                    campaign-id: campaign-id,
                    milestone: milestone,
                })
                ERR_NOT_FOUND
            ))
        )
        (asserts! (is-eq tx-sender (get recipient campaign)) ERR_NOT_AUTHORIZED)
        (asserts! (get completed milestone-data) ERR_MILESTONE_NOT_REACHED)
        (asserts! (not (get withdrawn milestone-data)) ERR_ALREADY_WITHDRAWN)

        (try! (as-contract (stx-transfer? (get amount milestone-data) tx-sender
            (get recipient campaign)
        )))

        (map-set milestones {
            campaign-id: campaign-id,
            milestone: milestone,
        }
            (merge milestone-data { withdrawn: true })
        )

        (ok true)
    )
)

(define-public (emergency-pause (campaign-id uint))
    (let ((campaign (unwrap! (map-get? campaigns campaign-id) ERR_NOT_FOUND)))
        (asserts!
            (or
                (is-eq tx-sender CONTRACT_OWNER)
                (is-eq tx-sender (get created-by campaign))
            )
            ERR_NOT_AUTHORIZED
        )
        (asserts! (get is-active campaign) ERR_CAMPAIGN_ENDED)

        (map-set campaigns campaign-id (merge campaign { is-active: false }))

        (ok true)
    )
)

(define-public (emergency-resume (campaign-id uint))
    (let ((campaign (unwrap! (map-get? campaigns campaign-id) ERR_NOT_FOUND)))
        (asserts!
            (or
                (is-eq tx-sender CONTRACT_OWNER)
                (is-eq tx-sender (get created-by campaign))
            )
            ERR_NOT_AUTHORIZED
        )
        (asserts! (not (get is-active campaign)) ERR_CAMPAIGN_ACTIVE)
        (asserts! (< stacks-block-height (get end-block campaign))
            ERR_CAMPAIGN_ENDED
        )

        (map-set campaigns campaign-id (merge campaign { is-active: true }))

        (ok true)
    )
)
