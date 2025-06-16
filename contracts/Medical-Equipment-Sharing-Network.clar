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
