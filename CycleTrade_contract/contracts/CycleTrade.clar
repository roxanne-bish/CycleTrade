;; title: CycleTrade
;; version: 1.0.0
;; summary: Circular economy protocol tokenizing waste-to-energy conversion, recycling infrastructure, and closed-loop manufacturing
;; description: This contract enables the creation and management of synthetic instruments representing
;;              circular economy assets including waste conversion facilities, recycling operations,
;;              and closed-loop manufacturing systems.

;; traits
;;

;; token definitions
;; SIP-010 compliant fungible token for CycleTrade credits
(define-fungible-token cycle-credit)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-inactive (err u106))
(define-constant err-invalid-params (err u107))

;; Asset types in the circular economy
(define-constant asset-type-waste-to-energy u1)
(define-constant asset-type-recycling u2)
(define-constant asset-type-manufacturing u3)

;; data vars
(define-data-var next-asset-id uint u1)
(define-data-var next-certificate-id uint u1)
(define-data-var total-credits-issued uint u0)
(define-data-var protocol-fee-percent uint u250) ;; 2.5% (basis points)

;; data maps
;; Circular economy assets (facilities, infrastructure)
(define-map assets
    { asset-id: uint }
    {
        owner: principal,
        asset-type: uint,
        name: (string-ascii 50),
        capacity: uint, ;; capacity in standard units
        efficiency-rating: uint, ;; 0-100 scale
        location: (string-ascii 100),
        active: bool,
        total-output: uint,
        created-at: uint
    }
)

;; Environmental impact certificates
(define-map certificates
    { certificate-id: uint }
    {
        asset-id: uint,
        issuer: principal,
        amount: uint, ;; amount of waste processed/recycled/manufactured
        energy-generated: uint, ;; in kWh or equivalent units
        co2-offset: uint, ;; in kg CO2
        timestamp: uint,
        verified: bool
    }
)

;; Synthetic instruments representing pooled assets
(define-map synthetic-instruments
    { instrument-id: uint }
    {
        name: (string-ascii 50),
        asset-type: uint,
        total-value: uint,
        credit-backing: uint,
        creator: principal,
        active: bool
    }
)

;; Asset ownership records
(define-map asset-operators
    { asset-id: uint, operator: principal }
    { authorized: bool }
)

;; Credit balances per asset type
(define-map typed-credit-balance
    { owner: principal, asset-type: uint }
    { balance: uint }
)

;; public functions

;; Initialize the protocol (one-time setup)
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (try! (ft-mint? cycle-credit u1000000000000 contract-owner)) ;; Initial supply
        (var-set total-credits-issued u1000000000000)
        (ok true)
    )
)

;; Register a new circular economy asset
(define-public (register-asset
    (asset-type uint)
    (name (string-ascii 50))
    (capacity uint)
    (efficiency-rating uint)
    (location (string-ascii 100)))
    (let
        (
            (asset-id (var-get next-asset-id))
        )
        (asserts! (or (is-eq asset-type asset-type-waste-to-energy)
                     (or (is-eq asset-type asset-type-recycling)
                         (is-eq asset-type asset-type-manufacturing))) err-invalid-params)
        (asserts! (<= efficiency-rating u100) err-invalid-params)
        (asserts! (> capacity u0) err-invalid-params)

        (map-set assets
            { asset-id: asset-id }
            {
                owner: tx-sender,
                asset-type: asset-type,
                name: name,
                capacity: capacity,
                efficiency-rating: efficiency-rating,
                location: location,
                active: true,
                total-output: u0,
                created-at: stacks-block-height
            }
        )

        (var-set next-asset-id (+ asset-id u1))
        (ok asset-id)
    )
)

;; Issue an environmental impact certificate
(define-public (issue-certificate
    (asset-id uint)
    (amount uint)
    (energy-generated uint)
    (co2-offset uint))
    (let
        (
            (asset (unwrap! (map-get? assets { asset-id: asset-id }) err-not-found))
            (certificate-id (var-get next-certificate-id))
        )
        (asserts! (is-eq tx-sender (get owner asset)) err-unauthorized)
        (asserts! (get active asset) err-inactive)
        (asserts! (> amount u0) err-invalid-amount)

        ;; Record certificate
        (map-set certificates
            { certificate-id: certificate-id }
            {
                asset-id: asset-id,
                issuer: tx-sender,
                amount: amount,
                energy-generated: energy-generated,
                co2-offset: co2-offset,
                timestamp: stacks-block-height,
                verified: false
            }
        )

        ;; Update asset total output
        (map-set assets
            { asset-id: asset-id }
            (merge asset { total-output: (+ (get total-output asset) amount) })
        )

        (var-set next-certificate-id (+ certificate-id u1))
        (ok certificate-id)
    )
)

;; Verify a certificate and mint credits (only contract owner can verify)
(define-public (verify-certificate (certificate-id uint))
    (let
        (
            (certificate (unwrap! (map-get? certificates { certificate-id: certificate-id }) err-not-found))
            (asset (unwrap! (map-get? assets { asset-id: (get asset-id certificate) }) err-not-found))
            ;; Calculate credits based on amount, energy, and CO2 offset
            (credits-to-mint (+ (get amount certificate)
                              (/ (get energy-generated certificate) u10)
                              (/ (get co2-offset certificate) u100)))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (get verified certificate)) err-already-exists)

        ;; Mark certificate as verified
        (map-set certificates
            { certificate-id: certificate-id }
            (merge certificate { verified: true })
        )

        ;; Mint credits to asset owner
        (try! (ft-mint? cycle-credit credits-to-mint (get issuer certificate)))

        ;; Update typed balance
        (update-typed-balance (get issuer certificate) (get asset-type asset) credits-to-mint)

        (var-set total-credits-issued (+ (var-get total-credits-issued) credits-to-mint))
        (ok credits-to-mint)
    )
)

;; Transfer credits between users
(define-public (transfer-credits (amount uint) (recipient principal))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (ft-transfer? cycle-credit amount tx-sender recipient))
        (ok true)
    )
)

;; Create a synthetic instrument backed by multiple assets
(define-public (create-synthetic-instrument
    (name (string-ascii 50))
    (asset-type uint)
    (credit-backing uint))
    (let
        (
            (instrument-id (var-get next-asset-id))
            (sender-balance (ft-get-balance cycle-credit tx-sender))
        )
        (asserts! (>= sender-balance credit-backing) err-insufficient-balance)
        (asserts! (> credit-backing u0) err-invalid-amount)

        ;; Lock credits as backing
        (try! (ft-transfer? cycle-credit credit-backing tx-sender (as-contract tx-sender)))

        ;; Create synthetic instrument
        (map-set synthetic-instruments
            { instrument-id: instrument-id }
            {
                name: name,
                asset-type: asset-type,
                total-value: credit-backing,
                credit-backing: credit-backing,
                creator: tx-sender,
                active: true
            }
        )

        (ok instrument-id)
    )
)

;; Authorize an operator for an asset
(define-public (authorize-operator (asset-id uint) (operator principal))
    (let
        (
            (asset (unwrap! (map-get? assets { asset-id: asset-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner asset)) err-unauthorized)

        (map-set asset-operators
            { asset-id: asset-id, operator: operator }
            { authorized: true }
        )
        (ok true)
    )
)

;; Deactivate an asset
(define-public (deactivate-asset (asset-id uint))
    (let
        (
            (asset (unwrap! (map-get? assets { asset-id: asset-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner asset)) err-unauthorized)

        (map-set assets
            { asset-id: asset-id }
            (merge asset { active: false })
        )
        (ok true)
    )
)

;; Update protocol fee (owner only)
(define-public (update-protocol-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-params) ;; Max 10%
        (var-set protocol-fee-percent new-fee)
        (ok true)
    )
)

;; read only functions

;; Get asset details
(define-read-only (get-asset (asset-id uint))
    (map-get? assets { asset-id: asset-id })
)

;; Get certificate details
(define-read-only (get-certificate (certificate-id uint))
    (map-get? certificates { certificate-id: certificate-id })
)

;; Get synthetic instrument details
(define-read-only (get-synthetic-instrument (instrument-id uint))
    (map-get? synthetic-instruments { instrument-id: instrument-id })
)

;; Get credit balance
(define-read-only (get-credit-balance (account principal))
    (ok (ft-get-balance cycle-credit account))
)

;; Get typed credit balance
(define-read-only (get-typed-balance (owner principal) (asset-type uint))
    (default-to
        { balance: u0 }
        (map-get? typed-credit-balance { owner: owner, asset-type: asset-type })
    )
)

;; Check if operator is authorized
(define-read-only (is-authorized-operator (asset-id uint) (operator principal))
    (default-to
        { authorized: false }
        (map-get? asset-operators { asset-id: asset-id, operator: operator })
    )
)

;; Get protocol statistics
(define-read-only (get-protocol-stats)
    (ok {
        total-assets: (- (var-get next-asset-id) u1),
        total-certificates: (- (var-get next-certificate-id) u1),
        total-credits-issued: (var-get total-credits-issued),
        protocol-fee: (var-get protocol-fee-percent)
    })
)

;; Get token information
(define-read-only (get-name)
    (ok "CycleTrade Credit")
)

(define-read-only (get-symbol)
    (ok "CYCLE")
)

(define-read-only (get-decimals)
    (ok u6)
)

(define-read-only (get-total-supply)
    (ok (var-get total-credits-issued))
)

;; private functions

;; Update typed balance for an account
(define-private (update-typed-balance (owner principal) (asset-type uint) (amount uint))
    (let
        (
            (current-balance (get balance (get-typed-balance owner asset-type)))
        )
        (map-set typed-credit-balance
            { owner: owner, asset-type: asset-type }
            { balance: (+ current-balance amount) }
        )
    )
)
