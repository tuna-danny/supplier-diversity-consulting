;; Supplier Diversity Inclusion Platform
;; Supplier identification, certification verification, program development, and compliance reporting

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-certified (err u103))

(define-map diverse-suppliers
    { supplier-id: uint }
    {
        supplier-address: principal,
        business-name: (string-ascii 100),
        diversity-category: (string-ascii 50),
        registered-at: uint,
        active: bool
    }
)

(define-map certifications
    { supplier-id: uint }
    {
        certification-type: (string-ascii 50),
        verified-by: principal,
        issued-date: uint,
        expiration-date: uint,
        status: (string-ascii 20)
    }
)

(define-map diversity-programs
    { program-id: uint }
    {
        organization: principal,
        program-name: (string-ascii 100),
        target-percentage: uint,
        created-by: principal,
        created-at: uint
    }
)

(define-map compliance-reports
    { organization: principal, period: uint }
    {
        diverse-spend: uint,
        total-spend: uint,
        compliance-rate: uint,
        reported-by: principal,
        reported-at: uint
    }
)

(define-map authorized-consultants
    { consultant: principal }
    { active: bool, expertise: (string-ascii 50) }
)

(define-data-var supplier-nonce uint u0)
(define-data-var program-nonce uint u0)

(define-public (register-supplier (business-name (string-ascii 100)) (diversity-category (string-ascii 50)))
    (let
        (
            (supplier-id (+ (var-get supplier-nonce) u1))
        )
        (map-set diverse-suppliers
            { supplier-id: supplier-id }
            {
                supplier-address: tx-sender,
                business-name: business-name,
                diversity-category: diversity-category,
                registered-at: stacks-block-height,
                active: true
            }
        )
        (var-set supplier-nonce supplier-id)
        (ok supplier-id)
    )
)

(define-public (verify-certification (supplier-id uint) (certification-type (string-ascii 50)) (expiration-date uint))
    (let
        (
            (supplier (unwrap! (map-get? diverse-suppliers { supplier-id: supplier-id }) err-not-found))
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (map-set certifications
            { supplier-id: supplier-id }
            {
                certification-type: certification-type,
                verified-by: tx-sender,
                issued-date: stacks-block-height,
                expiration-date: expiration-date,
                status: "active"
            }
        )
        (ok true)
    )
)

(define-public (create-diversity-program (organization principal) (program-name (string-ascii 100)) (target-percentage uint))
    (let
        (
            (program-id (+ (var-get program-nonce) u1))
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (asserts! (<= target-percentage u100) err-not-found)
        (map-set diversity-programs
            { program-id: program-id }
            {
                organization: organization,
                program-name: program-name,
                target-percentage: target-percentage,
                created-by: tx-sender,
                created-at: stacks-block-height
            }
        )
        (var-set program-nonce program-id)
        (ok program-id)
    )
)

(define-public (submit-compliance-report (organization principal) (period uint) (diverse-spend uint) (total-spend uint))
    (let
        (
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
            (compliance-rate (if (> total-spend u0)
                (/ (* diverse-spend u100) total-spend)
                u0))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (map-set compliance-reports
            { organization: organization, period: period }
            {
                diverse-spend: diverse-spend,
                total-spend: total-spend,
                compliance-rate: compliance-rate,
                reported-by: tx-sender,
                reported-at: stacks-block-height
            }
        )
        (ok compliance-rate)
    )
)

(define-public (add-consultant (consultant principal) (expertise (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-consultants
            { consultant: consultant }
            { active: true, expertise: expertise }
        )
        (ok true)
    )
)

(define-public (update-certification-status (supplier-id uint) (new-status (string-ascii 20)))
    (let
        (
            (certification (unwrap! (map-get? certifications { supplier-id: supplier-id }) err-not-found))
            (consultant-info (unwrap! (map-get? authorized-consultants { consultant: tx-sender }) err-unauthorized))
        )
        (asserts! (get active consultant-info) err-unauthorized)
        (map-set certifications
            { supplier-id: supplier-id }
            (merge certification { status: new-status })
        )
        (ok true)
    )
)

(define-read-only (get-supplier (supplier-id uint))
    (ok (map-get? diverse-suppliers { supplier-id: supplier-id }))
)

(define-read-only (get-certification (supplier-id uint))
    (ok (map-get? certifications { supplier-id: supplier-id }))
)

(define-read-only (get-diversity-program (program-id uint))
    (ok (map-get? diversity-programs { program-id: program-id }))
)

(define-read-only (get-compliance-report (organization principal) (period uint))
    (ok (map-get? compliance-reports { organization: organization, period: period }))
)

