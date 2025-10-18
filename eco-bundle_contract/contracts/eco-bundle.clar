;; title: eco-bundle
;; version: 1.0.0
;; summary: Carbon credit portfolio bundling system
;; description: A smart contract for creating diversified carbon credit portfolios
;; from multiple offset project types (reforestation, renewable energy, ocean conservation, etc.)

;; traits
;;

;; token definitions
;; Define a fungible token to represent bundled carbon credits
(define-fungible-token carbon-bundle-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-project-exists (err u104))
(define-constant err-project-inactive (err u105))
(define-constant err-invalid-allocation (err u106))
(define-constant err-bundle-exists (err u107))
(define-constant err-unauthorized (err u108))

;; Project types for carbon offset categorization
(define-constant project-type-reforestation u1)
(define-constant project-type-renewable-energy u2)
(define-constant project-type-ocean-conservation u3)
(define-constant project-type-soil-carbon u4)
(define-constant project-type-direct-air-capture u5)

;; data vars
;;
(define-data-var next-project-id uint u1)
(define-data-var next-bundle-id uint u1)
(define-data-var total-credits-issued uint u0)

;; data maps
;;

;; Store carbon offset projects
(define-map projects
    uint
    {
        name: (string-ascii 50),
        project-type: uint,
        credits-available: uint,
        price-per-credit: uint,
        active: bool,
        registry-id: (string-ascii 100),
        owner: principal
    }
)

;; Store carbon credit bundles (portfolios)
(define-map bundles
    uint
    {
        name: (string-ascii 50),
        creator: principal,
        total-credits: uint,
        created-at: uint,
        active: bool
    }
)

;; Store allocation of projects within a bundle
(define-map bundle-allocations
    { bundle-id: uint, project-id: uint }
    {
        credits-allocated: uint,
        percentage: uint
    }
)

;; Track user balances per bundle
(define-map user-bundle-balances
    { user: principal, bundle-id: uint }
    uint
)

;; Track total supply per bundle
(define-map bundle-total-supply
    uint
    uint
)

;; public functions
;;

;; Register a new carbon offset project
(define-public (register-project
    (name (string-ascii 50))
    (project-type uint)
    (credits-available uint)
    (price-per-credit uint)
    (registry-id (string-ascii 100)))

    (let
        (
            (project-id (var-get next-project-id))
        )
        (asserts! (> credits-available u0) err-invalid-amount)
        (asserts! (> price-per-credit u0) err-invalid-amount)
        (asserts! (<= project-type project-type-direct-air-capture) err-not-found)
        (asserts! (>= project-type project-type-reforestation) err-not-found)

        (map-set projects project-id
            {
                name: name,
                project-type: project-type,
                credits-available: credits-available,
                price-per-credit: price-per-credit,
                active: true,
                registry-id: registry-id,
                owner: tx-sender
            }
        )

        (var-set next-project-id (+ project-id u1))
        (ok project-id)
    )
)

;; Create a diversified carbon credit bundle/portfolio
(define-public (create-bundle
    (name (string-ascii 50))
    (project-ids (list 10 uint))
    (credit-amounts (list 10 uint)))

    (let
        (
            (bundle-id (var-get next-bundle-id))
            (total-credits (fold + credit-amounts u0))
        )
        (asserts! (> total-credits u0) err-invalid-amount)
        (asserts! (is-eq (len project-ids) (len credit-amounts)) err-invalid-allocation)

        ;; Create the bundle
        (map-set bundles bundle-id
            {
                name: name,
                creator: tx-sender,
                total-credits: total-credits,
                created-at: stacks-block-height,
                active: true
            }
        )

        ;; Store allocations and validate projects
        (try! (validate-and-allocate bundle-id project-ids credit-amounts total-credits))

        ;; Initialize bundle supply
        (map-set bundle-total-supply bundle-id u0)

        (var-set next-bundle-id (+ bundle-id u1))
        (ok bundle-id)
    )
)

;; Purchase credits from a bundle
(define-public (purchase-bundle-credits
    (bundle-id uint)
    (amount uint))

    (let
        (
            (bundle (unwrap! (map-get? bundles bundle-id) err-not-found))
            (current-balance (default-to u0
                (map-get? user-bundle-balances { user: tx-sender, bundle-id: bundle-id })))
        )
        (asserts! (get active bundle) err-project-inactive)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Mint bundle tokens to user
        (try! (ft-mint? carbon-bundle-token amount tx-sender))

        ;; Update user balance
        (map-set user-bundle-balances
            { user: tx-sender, bundle-id: bundle-id }
            (+ current-balance amount)
        )

        ;; Update bundle total supply
        (map-set bundle-total-supply bundle-id
            (+ (default-to u0 (map-get? bundle-total-supply bundle-id)) amount)
        )

        (var-set total-credits-issued (+ (var-get total-credits-issued) amount))
        (ok true)
    )
)

;; Retire/burn carbon credits (representing actual carbon offset usage)
(define-public (retire-credits
    (bundle-id uint)
    (amount uint))

    (let
        (
            (current-balance (default-to u0
                (map-get? user-bundle-balances { user: tx-sender, bundle-id: bundle-id })))
        )
        (asserts! (>= current-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Burn tokens
        (try! (ft-burn? carbon-bundle-token amount tx-sender))

        ;; Update user balance
        (map-set user-bundle-balances
            { user: tx-sender, bundle-id: bundle-id }
            (- current-balance amount)
        )

        ;; Update bundle total supply
        (map-set bundle-total-supply bundle-id
            (- (default-to u0 (map-get? bundle-total-supply bundle-id)) amount)
        )

        (ok true)
    )
)

;; Transfer bundle credits between users
(define-public (transfer-bundle-credits
    (bundle-id uint)
    (amount uint)
    (recipient principal))

    (let
        (
            (sender-balance (default-to u0
                (map-get? user-bundle-balances { user: tx-sender, bundle-id: bundle-id })))
            (recipient-balance (default-to u0
                (map-get? user-bundle-balances { user: recipient, bundle-id: bundle-id })))
        )
        (asserts! (>= sender-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Transfer tokens
        (try! (ft-transfer? carbon-bundle-token amount tx-sender recipient))

        ;; Update sender balance
        (map-set user-bundle-balances
            { user: tx-sender, bundle-id: bundle-id }
            (- sender-balance amount)
        )

        ;; Update recipient balance
        (map-set user-bundle-balances
            { user: recipient, bundle-id: bundle-id }
            (+ recipient-balance amount)
        )

        (ok true)
    )
)

;; Update project availability (owner only)
(define-public (update-project-credits
    (project-id uint)
    (new-credits-available uint))

    (let
        (
            (project (unwrap! (map-get? projects project-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner project)) err-unauthorized)

        (map-set projects project-id
            (merge project { credits-available: new-credits-available })
        )
        (ok true)
    )
)

;; Deactivate a project
(define-public (deactivate-project (project-id uint))
    (let
        (
            (project (unwrap! (map-get? projects project-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner project)) err-unauthorized)

        (map-set projects project-id
            (merge project { active: false })
        )
        (ok true)
    )
)

;; read only functions
;;

;; Get project details
(define-read-only (get-project (project-id uint))
    (map-get? projects project-id)
)

;; Get bundle details
(define-read-only (get-bundle (bundle-id uint))
    (map-get? bundles bundle-id)
)

;; Get bundle allocation for a specific project
(define-read-only (get-bundle-allocation (bundle-id uint) (project-id uint))
    (map-get? bundle-allocations { bundle-id: bundle-id, project-id: project-id })
)

;; Get user balance for a specific bundle
(define-read-only (get-user-bundle-balance (user principal) (bundle-id uint))
    (ok (default-to u0 (map-get? user-bundle-balances { user: user, bundle-id: bundle-id })))
)

;; Get total supply for a bundle
(define-read-only (get-bundle-supply (bundle-id uint))
    (ok (default-to u0 (map-get? bundle-total-supply bundle-id)))
)

;; Get total credits issued across all bundles
(define-read-only (get-total-credits-issued)
    (ok (var-get total-credits-issued))
)

;; Get user's total token balance
(define-read-only (get-token-balance (user principal))
    (ok (ft-get-balance carbon-bundle-token user))
)

;; Get next project ID
(define-read-only (get-next-project-id)
    (ok (var-get next-project-id))
)

;; Get next bundle ID
(define-read-only (get-next-bundle-id)
    (ok (var-get next-bundle-id))
)

;; private functions
;;

;; Validate projects and create allocations
(define-private (validate-and-allocate
    (bundle-id uint)
    (project-ids (list 10 uint))
    (credit-amounts (list 10 uint))
    (total-credits uint))

    (begin
        (try! (fold validate-and-allocate-project
            project-ids
            (ok { bundle-id: bundle-id, amounts: credit-amounts, index: u0, total: total-credits })
        ))
        (ok true)
    )
)

;; Helper function to validate each project and create allocation
(define-private (validate-and-allocate-project
    (project-id uint)
    (state-response (response
        { bundle-id: uint, amounts: (list 10 uint), index: uint, total: uint }
        uint)))

    (match state-response
        state
        (let
            (
                (project (unwrap! (map-get? projects project-id) err-not-found))
                (credit-amount (unwrap! (element-at (get amounts state) (get index state)) err-invalid-allocation))
                (percentage (/ (* credit-amount u10000) (get total state)))
            )
            (asserts! (get active project) err-project-inactive)
            (asserts! (>= (get credits-available project) credit-amount) err-insufficient-balance)

            ;; Store allocation
            (map-set bundle-allocations
                { bundle-id: (get bundle-id state), project-id: project-id }
                {
                    credits-allocated: credit-amount,
                    percentage: percentage
                }
            )

            (ok (merge state { index: (+ (get index state) u1) }))
        )
        error
        (err error)
    )
)
