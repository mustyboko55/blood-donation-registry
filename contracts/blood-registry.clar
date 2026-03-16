;; Blood Donation Registry Smart Contract
;; A decentralized system for managing blood donations, donor verification, and rewards

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-donor-exists (err u102))
(define-constant err-donor-not-found (err u103))
(define-constant err-invalid-blood-type (err u104))
(define-constant err-not-eligible (err u105))
(define-constant err-invalid-quantity (err u106))
(define-constant err-insufficient-rewards (err u107))
(define-constant err-facility-not-found (err u108))
(define-constant err-already-facility (err u109))
(define-constant err-invalid-donation-id (err u110))
(define-constant err-donation-too-soon (err u111))
(define-constant err-donor-suspended (err u112))
(define-constant err-invalid-amount (err u113))
(define-constant err-insufficient-inventory (err u114))

;; Blood type constants
(define-constant blood-type-o-neg u1)
(define-constant blood-type-o-pos u2)
(define-constant blood-type-a-neg u3)
(define-constant blood-type-a-pos u4)
(define-constant blood-type-b-neg u5)
(define-constant blood-type-b-pos u6)
(define-constant blood-type-ab-neg u7)
(define-constant blood-type-ab-pos u8)

;; Reward and timing constants
(define-constant base-reward-amount u1000)
(define-constant rare-blood-multiplier u150)
(define-constant standard-multiplier u100)
(define-constant emergency-multiplier u200)
(define-constant minimum-donation-interval u4838400) ;; 56 days in blocks (approx 10 min per block)
(define-constant milestone-5-bonus u500)
(define-constant milestone-10-bonus u1500)
(define-constant milestone-25-bonus u5000)
(define-constant milestone-50-bonus u15000)

;; Data Variables
(define-data-var total-donors uint u0)
(define-data-var total-donations uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var emergency-mode bool false)
(define-data-var reward-pool uint u1000000)

;; Data Maps

;; Donor registry
(define-map donors
    principal
    {
        blood-type: uint,
        registered-at: uint,
        total-donations: uint,
        last-donation-block: uint,
        total-rewards-earned: uint,
        unclaimed-rewards: uint,
        is-verified: bool,
        is-suspended: bool,
        reputation-score: uint
    }
)

;; Healthcare facilities
(define-map authorized-facilities
    principal
    {
        name: (string-ascii 50),
        registered-at: uint,
        total-collections: uint,
        is-active: bool
    }
)

;; Donation records
(define-map donation-records
    uint
    {
        donor: principal,
        facility: principal,
        blood-type: uint,
        quantity: uint,
        donation-block: uint,
        reward-amount: uint,
        is-emergency: bool
    }
)

;; Blood inventory by type
(define-map blood-inventory
    uint
    {
        total-units: uint,
        available-units: uint,
        reserved-units: uint,
        last-updated: uint
    }
)

;; Donor donation history tracking
(define-map donor-donations
    { donor: principal, donation-index: uint }
    uint
)

;; Private Functions

;; Check if blood type is valid
(define-private (is-valid-blood-type (blood-type uint))
    (and (>= blood-type blood-type-o-neg) (<= blood-type blood-type-ab-pos))
)

;; Check if blood type is rare
(define-private (is-rare-blood-type (blood-type uint))
    (or (is-eq blood-type blood-type-o-neg) (is-eq blood-type blood-type-ab-neg))
)

;; Calculate reward multiplier based on blood type and emergency status
(define-private (calculate-multiplier (blood-type uint) (is-emergency bool))
    (let
        (
            (base-mult (if (is-rare-blood-type blood-type) rare-blood-multiplier standard-multiplier))
            (emergency-mult (if is-emergency emergency-multiplier u100))
        )
        (/ (* base-mult emergency-mult) u100)
    )
)

;; Calculate total reward including bonuses
(define-private (calculate-reward-amount (blood-type uint) (is-emergency bool) (donation-count uint))
    (let
        (
            (multiplier (calculate-multiplier blood-type is-emergency))
            (base-amount (/ (* base-reward-amount multiplier) u100))
            (milestone-bonus (get-milestone-bonus donation-count))
        )
        (+ base-amount milestone-bonus)
    )
)

;; Get milestone bonus based on donation count
(define-private (get-milestone-bonus (donation-count uint))
    (if (is-eq donation-count u50)
        milestone-50-bonus
        (if (is-eq donation-count u25)
            milestone-25-bonus
            (if (is-eq donation-count u10)
                milestone-10-bonus
                (if (is-eq donation-count u5)
                    milestone-5-bonus
                    u0
                )
            )
        )
    )
)

;; Check if donor can donate based on time interval
(define-private (can-donate-now (last-donation-block uint) (current-block uint))
    (>= (- current-block last-donation-block) minimum-donation-interval)
)

;; Read-Only Functions

;; Get donor information
(define-read-only (get-donor-info (donor principal))
    (map-get? donors donor)
)

;; Get donation record by ID
(define-read-only (get-donation-record (donation-id uint))
    (map-get? donation-records donation-id)
)

;; Get facility information
(define-read-only (get-facility-info (facility principal))
    (map-get? authorized-facilities facility)
)

;; Get blood inventory for a specific type
(define-read-only (get-blood-inventory (blood-type uint))
    (map-get? blood-inventory blood-type)
)

;; Get total number of donors
(define-read-only (get-total-donors)
    (ok (var-get total-donors))
)

;; Get total number of donations
(define-read-only (get-total-donations)
    (ok (var-get total-donations))
)

;; Get emergency mode status
(define-read-only (get-emergency-mode)
    (ok (var-get emergency-mode))
)

;; Check if donor is eligible to donate
(define-read-only (check-eligibility (donor principal))
    (match (map-get? donors donor)
        donor-data
            (if (get is-suspended donor-data)
                (ok false)
                (if (not (get is-verified donor-data))
                    (ok false)
                    (ok (>= (- burn-block-height (get last-donation-block donor-data)) minimum-donation-interval))
                )
            )
        (ok false)
    )
)

;; Calculate potential reward for a donor
(define-read-only (calculate-potential-reward (donor principal))
    (match (map-get? donors donor)
        donor-data
            (let
                (
                    (blood-type (get blood-type donor-data))
                    (donation-count (get total-donations donor-data))
                    (is-emergency (var-get emergency-mode))
                )
                (ok (calculate-reward-amount blood-type is-emergency (+ donation-count u1)))
            )
        err-donor-not-found
    )
)

;; Get donor's donation history
(define-read-only (get-donor-donation-id (donor principal) (index uint))
    (map-get? donor-donations { donor: donor, donation-index: index })
)

;; Get reward pool balance
(define-read-only (get-reward-pool-balance)
    (ok (var-get reward-pool))
)

;; Public Functions

;; Register a new donor
(define-public (register-donor (blood-type uint))
    (let
        (
            (donor tx-sender)
        )
        (asserts! (is-valid-blood-type blood-type) err-invalid-blood-type)
        (asserts! (is-none (map-get? donors donor)) err-donor-exists)
        
        (map-set donors donor {
            blood-type: blood-type,
            registered-at: burn-block-height,
            total-donations: u0,
            last-donation-block: u0,
            total-rewards-earned: u0,
            unclaimed-rewards: u0,
            is-verified: true,
            is-suspended: false,
            reputation-score: u100
        })
        
        (var-set total-donors (+ (var-get total-donors) u1))
        (ok true)
    )
)

;; Record a new donation
(define-public (record-donation (donor principal) (quantity uint))
    (let
        (
            (facility tx-sender)
            (donation-id (+ (var-get total-donations) u1))
            (current-emergency (var-get emergency-mode))
        )
        (asserts! (is-some (map-get? authorized-facilities facility)) err-not-authorized)
        (asserts! (> quantity u0) err-invalid-quantity)
        
        (match (map-get? donors donor)
            donor-data
                (begin
                    (asserts! (get is-verified donor-data) err-not-eligible)
                    (asserts! (not (get is-suspended donor-data)) err-donor-suspended)
                    (asserts! (can-donate-now (get last-donation-block donor-data) burn-block-height) err-donation-too-soon)
                    
                    (let
                        (
                            (blood-type (get blood-type donor-data))
                            (new-total-donations (+ (get total-donations donor-data) u1))
                            (reward-amount (calculate-reward-amount blood-type current-emergency new-total-donations))
                        )
                        
                        ;; Update donor record
                        (map-set donors donor (merge donor-data {
                            total-donations: new-total-donations,
                            last-donation-block: burn-block-height,
                            total-rewards-earned: (+ (get total-rewards-earned donor-data) reward-amount),
                            unclaimed-rewards: (+ (get unclaimed-rewards donor-data) reward-amount),
                            reputation-score: (+ (get reputation-score donor-data) u10)
                        }))
                        
                        ;; Create donation record
                        (map-set donation-records donation-id {
                            donor: donor,
                            facility: facility,
                            blood-type: blood-type,
                            quantity: quantity,
                            donation-block: burn-block-height,
                            reward-amount: reward-amount,
                            is-emergency: current-emergency
                        })
                        
                        ;; Update donor donation history
                        (map-set donor-donations 
                            { donor: donor, donation-index: new-total-donations }
                            donation-id
                        )
                        
                        ;; Update blood inventory
                        (match (map-get? blood-inventory blood-type)
                            inventory-data
                                (map-set blood-inventory blood-type {
                                    total-units: (+ (get total-units inventory-data) quantity),
                                    available-units: (+ (get available-units inventory-data) quantity),
                                    reserved-units: (get reserved-units inventory-data),
                                    last-updated: burn-block-height
                                })
                            (map-set blood-inventory blood-type {
                                total-units: quantity,
                                available-units: quantity,
                                reserved-units: u0,
                                last-updated: burn-block-height
                            })
                        )
                        
                        ;; Update facility stats
                        (match (map-get? authorized-facilities facility)
                            facility-data
                                (begin
                                    (map-set authorized-facilities facility 
                                        (merge facility-data { 
                                            total-collections: (+ (get total-collections facility-data) u1)
                                        })
                                    )
                                    true
                                )
                            false
                        )
                        
                        (var-set total-donations donation-id)
                        (ok donation-id)
                    )
                )
            err-donor-not-found
        )
    )
)

;; Claim accumulated rewards
(define-public (claim-rewards)
    (let
        (
            (donor tx-sender)
        )
        (match (map-get? donors donor)
            donor-data
                (let
                    (
                        (unclaimed (get unclaimed-rewards donor-data))
                    )
                    (asserts! (> unclaimed u0) err-insufficient-rewards)
                    (asserts! (>= (var-get reward-pool) unclaimed) err-insufficient-rewards)
                    
                    (map-set donors donor (merge donor-data {
                        unclaimed-rewards: u0
                    }))
                    
                    (var-set reward-pool (- (var-get reward-pool) unclaimed))
                    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) unclaimed))
                    
                    (ok unclaimed)
                )
            err-donor-not-found
        )
    )
)

;; Transfer blood units (usage tracking)
(define-public (transfer-blood (blood-type uint) (quantity uint))
    (let
        (
            (facility tx-sender)
        )
        (asserts! (is-some (map-get? authorized-facilities facility)) err-not-authorized)
        (asserts! (is-valid-blood-type blood-type) err-invalid-blood-type)
        (asserts! (> quantity u0) err-invalid-quantity)
        
        (match (map-get? blood-inventory blood-type)
            inventory-data
                (begin
                    (asserts! (>= (get available-units inventory-data) quantity) err-insufficient-inventory)
                    
                    (map-set blood-inventory blood-type {
                        total-units: (get total-units inventory-data),
                        available-units: (- (get available-units inventory-data) quantity),
                        reserved-units: (get reserved-units inventory-data),
                        last-updated: burn-block-height
                    })
                    
                    (ok true)
                )
            err-invalid-blood-type
        )
    )
)

;; Administrative Functions

;; Add authorized healthcare facility
(define-public (add-facility (facility principal) (name (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? authorized-facilities facility)) err-already-facility)
        
        (map-set authorized-facilities facility {
            name: name,
            registered-at: burn-block-height,
            total-collections: u0,
            is-active: true
        })
        
        (ok true)
    )
)

;; Toggle emergency mode
(define-public (set-emergency-mode (enabled bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set emergency-mode enabled)
        (ok true)
    )
)

;; Suspend a donor
(define-public (suspend-donor (donor principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (match (map-get? donors donor)
            donor-data
                (begin
                    (map-set donors donor (merge donor-data { is-suspended: true }))
                    (ok true)
                )
            err-donor-not-found
        )
    )
)

;; Reinstate a suspended donor
(define-public (reinstate-donor (donor principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (match (map-get? donors donor)
            donor-data
                (begin
                    (map-set donors donor (merge donor-data { is-suspended: false }))
                    (ok true)
                )
            err-donor-not-found
        )
    )
)

;; Deactivate a facility
(define-public (deactivate-facility (facility principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (match (map-get? authorized-facilities facility)
            facility-data
                (begin
                    (map-set authorized-facilities facility (merge facility-data { is-active: false }))
                    (ok true)
                )
            err-facility-not-found
        )
    )
)

;; Fund reward pool
(define-public (fund-reward-pool (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (var-set reward-pool (+ (var-get reward-pool) amount))
        (ok true)
    )
)

;; Update donor verification status
(define-public (verify-donor (donor principal) (verified bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (match (map-get? donors donor)
            donor-data
                (begin
                    (map-set donors donor (merge donor-data { is-verified: verified }))
                    (ok true)
                )
            err-donor-not-found
        )
    )
)

