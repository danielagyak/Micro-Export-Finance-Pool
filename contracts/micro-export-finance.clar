(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_INSUFFICIENT_FUNDS (err u101))
(define-constant ERR_POOL_NOT_FOUND (err u102))
(define-constant ERR_LOAN_NOT_FOUND (err u103))
(define-constant ERR_ALREADY_FUNDED (err u104))
(define-constant ERR_NOT_ACTIVE (err u105))
(define-constant ERR_ALREADY_REPAID (err u106))
(define-constant ERR_INVALID_AMOUNT (err u107))
(define-constant ERR_COLLATERAL_INSUFFICIENT (err u108))
(define-constant ERR_POOL_CLOSED (err u109))

(define-data-var next-pool-id uint u1)
(define-data-var next-loan-id uint u1)
(define-data-var platform-fee-rate uint u250)

(define-map pools uint {
    creator: principal,
    target-amount: uint,
    current-amount: uint,
    collateral-ratio: uint,
    interest-rate: uint,
    duration-blocks: uint,
    status: (string-ascii 20),
    created-at: uint
})

(define-map pool-contributors {pool-id: uint, contributor: principal} {
    amount: uint,
    shares: uint
})

(define-map loans uint {
    borrower: principal,
    pool-id: uint,
    amount: uint,
    collateral-amount: uint,
    interest-rate: uint,
    duration-blocks: uint,
    funded-at: uint,
    status: (string-ascii 20),
    repaid-amount: uint
})

(define-map user-collateral principal uint)

(define-public (create-pool (target-amount uint) (collateral-ratio uint) (interest-rate uint) (duration-blocks uint))
    (let ((pool-id (var-get next-pool-id)))
        (asserts! (> target-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (> collateral-ratio u100) ERR_INVALID_AMOUNT)
        (asserts! (> interest-rate u0) ERR_INVALID_AMOUNT)
        (asserts! (> duration-blocks u144) ERR_INVALID_AMOUNT)
        (map-set pools pool-id {
            creator: tx-sender,
            target-amount: target-amount,
            current-amount: u0,
            collateral-ratio: collateral-ratio,
            interest-rate: interest-rate,
            duration-blocks: duration-blocks,
            status: "active",
            created-at: block-height
        })
        (var-set next-pool-id (+ pool-id u1))
        (ok pool-id)
    )
)

(define-public (contribute-to-pool (pool-id uint) (amount uint))
    (let (
        (pool (unwrap! (map-get? pools pool-id) ERR_POOL_NOT_FOUND))
        (current-contribution (default-to u0 (get amount (map-get? pool-contributors {pool-id: pool-id, contributor: tx-sender}))))
        (new-total (+ (get current-amount pool) amount))
        (shares (/ (* amount u1000000) (get target-amount pool)))
    )
        (asserts! (is-eq (get status pool) "active") ERR_NOT_ACTIVE)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= new-total (get target-amount pool)) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set pool-contributors {pool-id: pool-id, contributor: tx-sender} {
            amount: (+ current-contribution amount),
            shares: shares
        })
        (map-set pools pool-id (merge pool {current-amount: new-total}))
        (if (is-eq new-total (get target-amount pool))
            (map-set pools pool-id (merge pool {status: "funded", current-amount: new-total}))
            true
        )
        (ok true)
    )
)

(define-public (deposit-collateral (amount uint))
    (let ((current-collateral (default-to u0 (map-get? user-collateral tx-sender))))
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (map-set user-collateral tx-sender (+ current-collateral amount))
        (ok true)
    )
)

(define-public (request-loan (pool-id uint) (amount uint))
    (let (
        (pool (unwrap! (map-get? pools pool-id) ERR_POOL_NOT_FOUND))
        (loan-id (var-get next-loan-id))
        (user-collateral-amount (default-to u0 (map-get? user-collateral tx-sender)))
        (required-collateral (/ (* amount (get collateral-ratio pool)) u100))
    )
        (asserts! (is-eq (get status pool) "funded") ERR_NOT_ACTIVE)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= amount (get current-amount pool)) ERR_INSUFFICIENT_FUNDS)
        (asserts! (>= user-collateral-amount required-collateral) ERR_COLLATERAL_INSUFFICIENT)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (map-set loans loan-id {
            borrower: tx-sender,
            pool-id: pool-id,
            amount: amount,
            collateral-amount: required-collateral,
            interest-rate: (get interest-rate pool),
            duration-blocks: (get duration-blocks pool),
            funded-at: block-height,
            status: "active",
            repaid-amount: u0
        })
        (map-set pools pool-id (merge pool {current-amount: (- (get current-amount pool) amount)}))
        (map-set user-collateral tx-sender (- user-collateral-amount required-collateral))
        (var-set next-loan-id (+ loan-id u1))
        (ok loan-id)
    )
)

(define-public (repay-loan (loan-id uint) (amount uint))
    (let (
        (loan (unwrap! (map-get? loans loan-id) ERR_LOAN_NOT_FOUND))
        (total-due (+ (get amount loan) (/ (* (get amount loan) (get interest-rate loan)) u10000)))
        (new-repaid-amount (+ (get repaid-amount loan) amount))
        (platform-fee (/ (* amount (var-get platform-fee-rate)) u10000))
        (net-repayment (- amount platform-fee))
    )
        (asserts! (is-eq (get borrower loan) tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status loan) "active") ERR_NOT_ACTIVE)
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= new-repaid-amount total-due) ERR_INVALID_AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (try! (as-contract (stx-transfer? platform-fee tx-sender CONTRACT_OWNER)))
        (map-set loans loan-id (merge loan {repaid-amount: new-repaid-amount}))
        (if (is-eq new-repaid-amount total-due)
            (begin
                (map-set loans loan-id (merge loan {status: "repaid", repaid-amount: new-repaid-amount}))
                (let ((user-collateral-amount (default-to u0 (map-get? user-collateral tx-sender))))
                    (map-set user-collateral tx-sender (+ user-collateral-amount (get collateral-amount loan)))
                )
            )
            true
        )
        (try! (distribute-repayment (get pool-id loan) net-repayment))
        (ok true)
    )
)

(define-private (distribute-repayment (pool-id uint) (amount uint))
    (let ((pool (unwrap! (map-get? pools pool-id) ERR_POOL_NOT_FOUND)))
        (as-contract (stx-transfer? amount tx-sender (get creator pool)))
    )
)

(define-public (withdraw-collateral (amount uint))
    (let ((user-collateral-amount (default-to u0 (map-get? user-collateral tx-sender))))
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (>= user-collateral-amount amount) ERR_INSUFFICIENT_FUNDS)
        (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
        (map-set user-collateral tx-sender (- user-collateral-amount amount))
        (ok true)
    )
)

(define-public (close-pool (pool-id uint))
    (let ((pool (unwrap! (map-get? pools pool-id) ERR_POOL_NOT_FOUND)))
        (asserts! (is-eq (get creator pool) tx-sender) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status pool) "active") ERR_NOT_ACTIVE)
        (map-set pools pool-id (merge pool {status: "closed"}))
        (ok true)
    )
)

(define-read-only (get-pool (pool-id uint))
    (map-get? pools pool-id)
)

(define-read-only (get-loan (loan-id uint))
    (map-get? loans loan-id)
)

(define-read-only (get-user-collateral (user principal))
    (default-to u0 (map-get? user-collateral user))
)

(define-read-only (get-pool-contribution (pool-id uint) (contributor principal))
    (map-get? pool-contributors {pool-id: pool-id, contributor: contributor})
)

(define-read-only (calculate-loan-total (loan-id uint))
    (match (map-get? loans loan-id)
        loan (+ (get amount loan) (/ (* (get amount loan) (get interest-rate loan)) u10000))
        u0
    )
)

(define-read-only (get-platform-stats)
    {
        next-pool-id: (var-get next-pool-id),
        next-loan-id: (var-get next-loan-id),
        platform-fee-rate: (var-get platform-fee-rate)
    }
)

(define-public (set-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
        (asserts! (<= new-fee u1000) ERR_INVALID_AMOUNT)
        (var-set platform-fee-rate new-fee)
        (ok true)
    )
)