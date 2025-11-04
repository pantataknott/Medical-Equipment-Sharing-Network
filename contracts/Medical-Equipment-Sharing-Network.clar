(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_EQUIPMENT_NOT_FOUND (err u101))
(define-constant ERR_EQUIPMENT_NOT_AVAILABLE (err u102))
(define-constant ERR_INVALID_LEASE_DURATION (err u103))
(define-constant ERR_INSUFFICIENT_PAYMENT (err u104))
(define-constant ERR_LEASE_NOT_FOUND (err u105))
(define-constant ERR_LEASE_NOT_ACTIVE (err u106))
(define-constant ERR_NOT_LEASE_OWNER (err u107))
(define-constant ERR_HOSPITAL_NOT_REGISTERED (err u108))
(define-constant ERR_HOSPITAL_ALREADY_REGISTERED (err u109))
(define-constant ERR_FEEDBACK_ALREADY_SUBMITTED (err u110))
(define-constant ERR_INVALID_RATING (err u111))
(define-constant ERR_CANNOT_RATE_SELF (err u112))
(define-constant ERR_LEASE_NOT_COMPLETED (err u113))

(define-constant ERR_INSURANCE_NOT_FOUND (err u117))
(define-constant ERR_INSURANCE_EXPIRED (err u118))
(define-constant ERR_CLAIM_ALREADY_FILED (err u119))
(define-constant ERR_CLAIM_NOT_FOUND (err u120))
(define-constant ERR_INSUFFICIENT_INSURANCE_FUNDS (err u121))

(define-constant ERR_RESERVATION_NOT_FOUND (err u122))
(define-constant ERR_EQUIPMENT_RESERVED (err u123))
(define-constant ERR_INVALID_RESERVATION_DATE (err u124))
(define-constant ERR_RESERVATION_EXPIRED (err u125))
(define-constant ERR_NOT_RESERVATION_HOLDER (err u126))

(define-constant ERR_SALE_NOT_FOUND (err u127))
(define-constant ERR_EQUIPMENT_ON_SALE (err u128))
(define-constant ERR_CANNOT_BUY_OWN_EQUIPMENT (err u129))
(define-constant ERR_SALE_NOT_ACTIVE (err u130))

(define-map hospitals
    { hospital-id: principal }
    {
        name: (string-ascii 100),
        location: (string-ascii 100),
        contact: (string-ascii 100),
        verified: bool,
        active: bool
    }
)

(define-map equipment
    { equipment-id: uint }
    {
        owner: principal,
        name: (string-ascii 100),
        category: (string-ascii 50),
        description: (string-ascii 500),
        daily-rate: uint,
        available: bool,
        condition: (string-ascii 20),
        location: (string-ascii 100)
    }
)

(define-map leases
    { lease-id: uint }
    {
        equipment-id: uint,
        lessor: principal,
        lessee: principal,
        start-block: uint,
        duration-days: uint,
        daily-rate: uint,
        total-amount: uint,
        status: (string-ascii 20),
        created-at: uint
    }
)

(define-data-var next-equipment-id uint u1)
(define-data-var next-lease-id uint u1)
(define-data-var total-hospitals uint u0)
(define-data-var total-equipment uint u0)
(define-data-var total-leases uint u0)

(define-public (register-hospital (name (string-ascii 100)) (location (string-ascii 100)) (contact (string-ascii 100)))
    (let ((hospital-id tx-sender))
        (asserts! (is-none (map-get? hospitals { hospital-id: hospital-id })) ERR_HOSPITAL_ALREADY_REGISTERED)
        (map-set hospitals
            { hospital-id: hospital-id }
            {
                name: name,
                location: location,
                contact: contact,
                verified: false,
                active: true
            }
        )
        (var-set total-hospitals (+ (var-get total-hospitals) u1))
        (ok hospital-id)
    )
)

(define-public (verify-hospital (hospital-id principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
        (asserts! (is-some (map-get? hospitals { hospital-id: hospital-id })) ERR_HOSPITAL_NOT_REGISTERED)
        (map-set hospitals
            { hospital-id: hospital-id }
            (merge (unwrap-panic (map-get? hospitals { hospital-id: hospital-id }))
                   { verified: true })
        )
        (ok true)
    )
)

(define-public (list-equipment 
    (name (string-ascii 100))
    (category (string-ascii 50))
    (description (string-ascii 500))
    (daily-rate uint)
    (condition (string-ascii 20))
    (location (string-ascii 100)))
    (let ((equipment-id (var-get next-equipment-id))
          (hospital-data (map-get? hospitals { hospital-id: tx-sender })))
        (asserts! (is-some hospital-data) ERR_HOSPITAL_NOT_REGISTERED)
        (asserts! (get verified (unwrap-panic hospital-data)) ERR_NOT_AUTHORIZED)
        (map-set equipment
            { equipment-id: equipment-id }
            {
                owner: tx-sender,
                name: name,
                category: category,
                description: description,
                daily-rate: daily-rate,
                available: true,
                condition: condition,
                location: location
            }
        )
        (var-set next-equipment-id (+ equipment-id u1))
        (var-set total-equipment (+ (var-get total-equipment) u1))
        (ok equipment-id)
    )
)

(define-public (update-equipment-availability (equipment-id uint) (available bool))
    (let ((equipment-data (map-get? equipment { equipment-id: equipment-id })))
        (asserts! (is-some equipment-data) ERR_EQUIPMENT_NOT_FOUND)
        (asserts! (is-eq tx-sender (get owner (unwrap-panic equipment-data))) ERR_NOT_AUTHORIZED)
        (map-set equipment
            { equipment-id: equipment-id }
            (merge (unwrap-panic equipment-data) { available: available })
        )
        (ok true)
    )
)

(define-public (create-lease (equipment-id uint) (duration-days uint))
    (let ((equipment-data (map-get? equipment { equipment-id: equipment-id }))
          (lease-id (var-get next-lease-id))
          (hospital-data (map-get? hospitals { hospital-id: tx-sender })))
        (asserts! (is-some hospital-data) ERR_HOSPITAL_NOT_REGISTERED)
        (asserts! (get verified (unwrap-panic hospital-data)) ERR_NOT_AUTHORIZED)
        (asserts! (is-some equipment-data) ERR_EQUIPMENT_NOT_FOUND)
        (asserts! (get available (unwrap-panic equipment-data)) ERR_EQUIPMENT_NOT_AVAILABLE)
        (asserts! (> duration-days u0) ERR_INVALID_LEASE_DURATION)
        (let ((daily-rate (get daily-rate (unwrap-panic equipment-data)))
              (total-amount (* daily-rate duration-days))
              (owner (get owner (unwrap-panic equipment-data))))
            (asserts! (not (is-eq tx-sender owner)) ERR_NOT_AUTHORIZED)
            (try! (stx-transfer? total-amount tx-sender owner))
            (map-set equipment
                { equipment-id: equipment-id }
                (merge (unwrap-panic equipment-data) { available: false })
            )
            (map-set leases
                { lease-id: lease-id }
                {
                    equipment-id: equipment-id,
                    lessor: owner,
                    lessee: tx-sender,
                    start-block: stacks-block-height,
                    duration-days: duration-days,
                    daily-rate: daily-rate,
                    total-amount: total-amount,
                    status: "active",
                    created-at: stacks-block-height
                }
            )
            (var-set next-lease-id (+ lease-id u1))
            (var-set total-leases (+ (var-get total-leases) u1))
            (ok lease-id)
        )
    )
)

(define-public (complete-lease (lease-id uint))
    (let ((lease-data (map-get? leases { lease-id: lease-id })))
        (asserts! (is-some lease-data) ERR_LEASE_NOT_FOUND)
        (let ((lease (unwrap-panic lease-data))
              (equipment-data (map-get? equipment { equipment-id: (get equipment-id lease) })))
            (asserts! (or (is-eq tx-sender (get lessor lease)) (is-eq tx-sender (get lessee lease))) ERR_NOT_AUTHORIZED)
            (asserts! (is-eq (get status lease) "active") ERR_LEASE_NOT_ACTIVE)
            (map-set leases
                { lease-id: lease-id }
                (merge lease { status: "completed" })
            )
            (map-set equipment
                { equipment-id: (get equipment-id lease) }
                (merge (unwrap-panic equipment-data) { available: true })
            )
            (ok true)
        )
    )
)

(define-read-only (get-hospital (hospital-id principal))
    (map-get? hospitals { hospital-id: hospital-id })
)

(define-read-only (get-equipment (equipment-id uint))
    (map-get? equipment { equipment-id: equipment-id })
)

(define-read-only (get-lease (lease-id uint))
    (map-get? leases { lease-id: lease-id })
)

(define-read-only (get-available-equipment-by-category (category (string-ascii 50)))
    (ok category)
)

(define-read-only (get-equipment-by-owner (owner principal))
    (ok owner)
)

(define-read-only (get-leases-by-lessee (lessee principal))
    (ok lessee)
)

(define-read-only (get-contract-stats)
    {
        total-hospitals: (var-get total-hospitals),
        total-equipment: (var-get total-equipment),
        total-leases: (var-get total-leases),
        next-equipment-id: (var-get next-equipment-id),
        next-lease-id: (var-get next-lease-id)
    }
)

(define-read-only (calculate-lease-cost (equipment-id uint) (duration-days uint))
    (let ((equipment-data (map-get? equipment { equipment-id: equipment-id })))
        (match equipment-data
            equip (ok (* (get daily-rate equip) duration-days))
            ERR_EQUIPMENT_NOT_FOUND
        )
    )
)

(define-read-only (is-lease-expired (lease-id uint))
    (let ((lease-data (map-get? leases { lease-id: lease-id })))
        (match lease-data
            lease (let ((end-block (+ (get start-block lease) (* (get duration-days lease) u144))))
                    (ok (> stacks-block-height end-block)))
            ERR_LEASE_NOT_FOUND
        )
    )
)


(define-map feedback
    { lease-id: uint, reviewer: principal }
    {
        rating: uint,
        comment: (string-ascii 200),
        created-at: uint
    }
)

(define-map reputation-stats
    { hospital-id: principal }
    {
        total-ratings: uint,
        total-score: uint,
        avg-rating: uint
    }
)

(define-data-var total-feedback uint u0)


(define-public (submit-feedback (lease-id uint) (rating uint) (comment (string-ascii 200)))
    (let ((lease-data (map-get? leases { lease-id: lease-id })))
        (asserts! (is-some lease-data) ERR_LEASE_NOT_FOUND)
        (let ((lease (unwrap-panic lease-data)))
            (asserts! (is-eq (get status lease) "completed") ERR_LEASE_NOT_COMPLETED)
            (asserts! (or (is-eq tx-sender (get lessor lease)) (is-eq tx-sender (get lessee lease))) ERR_NOT_AUTHORIZED)
            (asserts! (and (>= rating u1) (<= rating u5)) ERR_INVALID_RATING)
            (asserts! (is-none (map-get? feedback { lease-id: lease-id, reviewer: tx-sender })) ERR_FEEDBACK_ALREADY_SUBMITTED)
            (let ((rated-hospital (if (is-eq tx-sender (get lessor lease)) (get lessee lease) (get lessor lease))))
                (asserts! (not (is-eq tx-sender rated-hospital)) ERR_CANNOT_RATE_SELF)
                (map-set feedback
                    { lease-id: lease-id, reviewer: tx-sender }
                    {
                        rating: rating,
                        comment: comment,
                        created-at: stacks-block-height
                    }
                )
                (unwrap-panic (update-reputation-stats rated-hospital rating))
                (var-set total-feedback (+ (var-get total-feedback) u1))
                (ok true)
            )
        )
    )
)


(define-public (update-reputation-stats (hospital-id principal) (new-rating uint))
    (let ((current-stats (default-to { total-ratings: u0, total-score: u0, avg-rating: u0 } 
                                     (map-get? reputation-stats { hospital-id: hospital-id }))))
        (let ((new-total-ratings (+ (get total-ratings current-stats) u1))
              (new-total-score (+ (get total-score current-stats) new-rating)))
            (let ((new-avg-rating (/ new-total-score new-total-ratings)))
                (map-set reputation-stats
                    { hospital-id: hospital-id }
                    {
                        total-ratings: new-total-ratings,
                        total-score: new-total-score,
                        avg-rating: new-avg-rating
                    }
                )
                (ok true)
            )
        )
    )
)

;; Read-only functions
(define-read-only (get-feedback (lease-id uint) (reviewer principal))
    (map-get? feedback { lease-id: lease-id, reviewer: reviewer })
)

(define-read-only (get-reputation-stats (hospital-id principal))
    (map-get? reputation-stats { hospital-id: hospital-id })
)

(define-read-only (get-reputation-score (hospital-id principal))
    (match (map-get? reputation-stats { hospital-id: hospital-id })
        stats (ok (get avg-rating stats))
        (ok u0)
    )
)

(define-map equipment-maintenance
    { equipment-id: uint }
    {
        next-maintenance-block: uint,
        maintenance-interval-blocks: uint,
        last-maintenance-block: uint,
        maintenance-required: bool,
        certified-by: (optional principal)
    }
)

(define-map maintenance-logs
    { equipment-id: uint, log-id: uint }
    {
        performed-by: principal,
        maintenance-type: (string-ascii 50),
        description: (string-ascii 200),
        performed-at: uint,
        next-due: uint
    }
)

(define-data-var next-maintenance-log-id uint u1)

(define-constant ERR_MAINTENANCE_REQUIRED (err u114))
(define-constant ERR_MAINTENANCE_NOT_DUE (err u115))
(define-constant ERR_INVALID_MAINTENANCE_INTERVAL (err u116))

(define-public (schedule-maintenance (equipment-id uint) (interval-blocks uint))
    (let ((equipment-data (map-get? equipment { equipment-id: equipment-id })))
        (asserts! (is-some equipment-data) ERR_EQUIPMENT_NOT_FOUND)
        (asserts! (is-eq tx-sender (get owner (unwrap-panic equipment-data))) ERR_NOT_AUTHORIZED)
        (asserts! (> interval-blocks u0) ERR_INVALID_MAINTENANCE_INTERVAL)
        (map-set equipment-maintenance
            { equipment-id: equipment-id }
            {
                next-maintenance-block: (+ stacks-block-height interval-blocks),
                maintenance-interval-blocks: interval-blocks,
                last-maintenance-block: stacks-block-height,
                maintenance-required: false,
                certified-by: (some tx-sender)
            }
        )
        (ok true)
    )
)

(define-public (log-maintenance (equipment-id uint) (maintenance-type (string-ascii 50)) (description (string-ascii 200)))
    (let ((equipment-data (map-get? equipment { equipment-id: equipment-id }))
          (maintenance-data (map-get? equipment-maintenance { equipment-id: equipment-id }))
          (log-id (var-get next-maintenance-log-id)))
        (asserts! (is-some equipment-data) ERR_EQUIPMENT_NOT_FOUND)
        (asserts! (is-eq tx-sender (get owner (unwrap-panic equipment-data))) ERR_NOT_AUTHORIZED)
        (asserts! (is-some maintenance-data) ERR_MAINTENANCE_NOT_DUE)
        (let ((maintenance (unwrap-panic maintenance-data))
              (new-next-due (+ stacks-block-height (get maintenance-interval-blocks maintenance))))
            (map-set maintenance-logs
                { equipment-id: equipment-id, log-id: log-id }
                {
                    performed-by: tx-sender,
                    maintenance-type: maintenance-type,
                    description: description,
                    performed-at: stacks-block-height,
                    next-due: new-next-due
                }
            )
            (map-set equipment-maintenance
                { equipment-id: equipment-id }
                (merge maintenance {
                    next-maintenance-block: new-next-due,
                    last-maintenance-block: stacks-block-height,
                    maintenance-required: false
                })
            )
            (var-set next-maintenance-log-id (+ log-id u1))
            (ok log-id)
        )
    )
)

(define-read-only (get-maintenance-status (equipment-id uint))
    (match (map-get? equipment-maintenance { equipment-id: equipment-id })
        maintenance (ok {
            next-due: (get next-maintenance-block maintenance),
            overdue: (> stacks-block-height (get next-maintenance-block maintenance)),
            last-performed: (get last-maintenance-block maintenance),
            certified-by: (get certified-by maintenance)
        })
        (err ERR_EQUIPMENT_NOT_FOUND)
    )
)

(define-read-only (is-equipment-lease-ready (equipment-id uint))
    (let ((equipment-data (map-get? equipment { equipment-id: equipment-id }))
          (maintenance-data (map-get? equipment-maintenance { equipment-id: equipment-id })))
        (match equipment-data
            equip (if (get available equip)
                    (match maintenance-data
                        maintenance (ok (<= stacks-block-height (get next-maintenance-block maintenance)))
                        (ok true))
                    (ok false))
            (err ERR_EQUIPMENT_NOT_FOUND))
    )
)


(define-map insurance-policies
    { equipment-id: uint }
    {
        premium-rate: uint,
        coverage-amount: uint,
        pool-balance: uint,
        active: bool,
        created-at: uint
    }
)

(define-map damage-claims
    { claim-id: uint }
    {
        lease-id: uint,
        equipment-id: uint,
        claimant: principal,
        damage-description: (string-ascii 200),
        claim-amount: uint,
        status: (string-ascii 20),
        filed-at: uint,
        resolved-at: (optional uint)
    }
)

(define-data-var next-claim-id uint u1)
(define-data-var total-insurance-pool uint u0)

(define-public (create-insurance-policy (equipment-id uint) (premium-rate uint) (coverage-amount uint))
    (let ((equipment-data (map-get? equipment { equipment-id: equipment-id })))
        (asserts! (is-some equipment-data) ERR_EQUIPMENT_NOT_FOUND)
        (asserts! (is-eq tx-sender (get owner (unwrap-panic equipment-data))) ERR_NOT_AUTHORIZED)
        (map-set insurance-policies
            { equipment-id: equipment-id }
            {
                premium-rate: premium-rate,
                coverage-amount: coverage-amount,
                pool-balance: u0,
                active: true,
                created-at: stacks-block-height
            }
        )
        (ok equipment-id)
    )
)

(define-public (pay-insurance-premium (equipment-id uint))
    (let ((policy-data (map-get? insurance-policies { equipment-id: equipment-id })))
        (asserts! (is-some policy-data) ERR_INSURANCE_NOT_FOUND)
        (let ((policy (unwrap-panic policy-data))
              (premium (get premium-rate policy)))
            (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
            (map-set insurance-policies
                { equipment-id: equipment-id }
                (merge policy { pool-balance: (+ (get pool-balance policy) premium) })
            )
            (var-set total-insurance-pool (+ (var-get total-insurance-pool) premium))
            (ok true)
        )
    )
)

(define-public (file-damage-claim (lease-id uint) (damage-description (string-ascii 200)) (claim-amount uint))
    (let ((lease-data (map-get? leases { lease-id: lease-id }))
          (claim-id (var-get next-claim-id)))
        (asserts! (is-some lease-data) ERR_LEASE_NOT_FOUND)
        (let ((lease (unwrap-panic lease-data))
              (policy-data (map-get? insurance-policies { equipment-id: (get equipment-id lease) })))
            (asserts! (or (is-eq tx-sender (get lessor lease)) (is-eq tx-sender (get lessee lease))) ERR_NOT_AUTHORIZED)
            (asserts! (is-some policy-data) ERR_INSURANCE_NOT_FOUND)
            (asserts! (get active (unwrap-panic policy-data)) ERR_INSURANCE_EXPIRED)
            (map-set damage-claims
                { claim-id: claim-id }
                {
                    lease-id: lease-id,
                    equipment-id: (get equipment-id lease),
                    claimant: tx-sender,
                    damage-description: damage-description,
                    claim-amount: claim-amount,
                    status: "pending",
                    filed-at: stacks-block-height,
                    resolved-at: none
                }
            )
            (var-set next-claim-id (+ claim-id u1))
            (ok claim-id)
        )
    )
)


(define-map reservations
    { reservation-id: uint }
    {
        equipment-id: uint,
        hospital: principal,
        start-block: uint,
        duration-days: uint,
        deposit-amount: uint,
        status: (string-ascii 20),
        created-at: uint
    }
)

(define-map equipment-reservation-status
    { equipment-id: uint }
    { reserved-until: uint, active-reservation-id: (optional uint) }
)

(define-data-var next-reservation-id uint u1)
(define-data-var reservation-deposit-rate uint u100)

(define-public (create-reservation (equipment-id uint) (start-block uint) (duration-days uint))
    (let ((equipment-data (map-get? equipment { equipment-id: equipment-id }))
          (reservation-id (var-get next-reservation-id))
          (deposit-amount (var-get reservation-deposit-rate)))
        (asserts! (is-some equipment-data) ERR_EQUIPMENT_NOT_FOUND)
        (asserts! (get available (unwrap-panic equipment-data)) ERR_EQUIPMENT_NOT_AVAILABLE)
        (asserts! (> duration-days u0) ERR_INVALID_LEASE_DURATION)
        (asserts! (>= start-block stacks-block-height) ERR_INVALID_RESERVATION_DATE)
        (try! (stx-transfer? deposit-amount tx-sender (as-contract tx-sender)))
        (map-set reservations
            { reservation-id: reservation-id }
            {
                equipment-id: equipment-id,
                hospital: tx-sender,
                start-block: start-block,
                duration-days: duration-days,
                deposit-amount: deposit-amount,
                status: "active",
                created-at: stacks-block-height
            }
        )
        (map-set equipment-reservation-status
            { equipment-id: equipment-id }
            { reserved-until: (+ start-block (* duration-days u144)), active-reservation-id: (some reservation-id) }
        )
        (var-set next-reservation-id (+ reservation-id u1))
        (ok reservation-id)
    )
)

(define-public (cancel-reservation (reservation-id uint))
    (let ((reservation-data (map-get? reservations { reservation-id: reservation-id })))
        (asserts! (is-some reservation-data) ERR_RESERVATION_NOT_FOUND)
        (let ((reservation (unwrap-panic reservation-data)))
            (asserts! (is-eq tx-sender (get hospital reservation)) ERR_NOT_RESERVATION_HOLDER)
            (asserts! (is-eq (get status reservation) "active") ERR_RESERVATION_EXPIRED)
            (try! (as-contract (stx-transfer? (get deposit-amount reservation) tx-sender (get hospital reservation))))
            (map-set reservations
                { reservation-id: reservation-id }
                (merge reservation { status: "cancelled" })
            )
            (map-delete equipment-reservation-status { equipment-id: (get equipment-id reservation) })
            (ok true)
        )
    )
)

(define-read-only (get-reservation (reservation-id uint))
    (map-get? reservations { reservation-id: reservation-id })
)

(define-read-only (is-equipment-reserved (equipment-id uint))
    (match (map-get? equipment-reservation-status { equipment-id: equipment-id })
        status (ok (< stacks-block-height (get reserved-until status)))
        (ok false)
    )
)

(define-map sale-listings
    { sale-id: uint }
    {
        equipment-id: uint,
        seller: principal,
        price: uint,
        status: (string-ascii 20),
        listed-at: uint
    }
)

(define-map equipment-sale-status
    { equipment-id: uint }
    { on-sale: bool, active-sale-id: (optional uint) }
)

(define-data-var next-sale-id uint u1)
(define-data-var total-sales uint u0)

(define-public (create-sale-listing (equipment-id uint) (price uint))
    (let ((equipment-data (map-get? equipment { equipment-id: equipment-id }))
          (sale-id (var-get next-sale-id)))
        (asserts! (is-some equipment-data) ERR_EQUIPMENT_NOT_FOUND)
        (asserts! (is-eq tx-sender (get owner (unwrap-panic equipment-data))) ERR_NOT_AUTHORIZED)
        (asserts! (get available (unwrap-panic equipment-data)) ERR_EQUIPMENT_NOT_AVAILABLE)
        (map-set sale-listings
            { sale-id: sale-id }
            { equipment-id: equipment-id, seller: tx-sender, price: price, status: "active", listed-at: stacks-block-height }
        )
        (map-set equipment-sale-status { equipment-id: equipment-id } { on-sale: true, active-sale-id: (some sale-id) })
        (var-set next-sale-id (+ sale-id u1))
        (ok sale-id)
    )
)

(define-public (purchase-equipment (sale-id uint))
    (let ((sale-data (map-get? sale-listings { sale-id: sale-id })))
        (asserts! (is-some sale-data) ERR_SALE_NOT_FOUND)
        (let ((sale (unwrap-panic sale-data))
              (equipment-data (map-get? equipment { equipment-id: (get equipment-id sale) })))
            (asserts! (is-eq (get status sale) "active") ERR_SALE_NOT_ACTIVE)
            (asserts! (not (is-eq tx-sender (get seller sale))) ERR_CANNOT_BUY_OWN_EQUIPMENT)
            (try! (stx-transfer? (get price sale) tx-sender (get seller sale)))
            (map-set equipment { equipment-id: (get equipment-id sale) } (merge (unwrap-panic equipment-data) { owner: tx-sender }))
            (map-set sale-listings { sale-id: sale-id } (merge sale { status: "completed" }))
            (map-delete equipment-sale-status { equipment-id: (get equipment-id sale) })
            (var-set total-sales (+ (var-get total-sales) u1))
            (ok true)
        )
    )
)

(define-public (cancel-sale-listing (sale-id uint))
    (let ((sale-data (map-get? sale-listings { sale-id: sale-id })))
        (asserts! (is-some sale-data) ERR_SALE_NOT_FOUND)
        (let ((sale (unwrap-panic sale-data)))
            (asserts! (is-eq tx-sender (get seller sale)) ERR_NOT_AUTHORIZED)
            (asserts! (is-eq (get status sale) "active") ERR_SALE_NOT_ACTIVE)
            (map-set sale-listings { sale-id: sale-id } (merge sale { status: "cancelled" }))
            (map-delete equipment-sale-status { equipment-id: (get equipment-id sale) })
            (ok true)
        )
    )
)

(define-read-only (get-sale-listing (sale-id uint))
    (map-get? sale-listings { sale-id: sale-id })
)

(define-read-only (is-equipment-on-sale (equipment-id uint))
    (match (map-get? equipment-sale-status { equipment-id: equipment-id })
        status (get on-sale status)
        false
    )
)
