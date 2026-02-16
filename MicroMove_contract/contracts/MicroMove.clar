;; title: MicroMove
;; version: 1.0.0
;; summary: Micromobility and last-mile urban transport trend exposure protocol
;; description: A decentralized protocol for managing micromobility vehicles (e-scooters, bikes, etc.)
;; and facilitating last-mile urban transport with transparent ride tracking, payments, and provider reputation.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-vehicle-unavailable (err u105))
(define-constant err-ride-not-active (err u106))
(define-constant err-insufficient-balance (err u107))

;; Vehicle types
(define-constant VEHICLE-TYPE-SCOOTER u1)
(define-constant VEHICLE-TYPE-BIKE u2)
(define-constant VEHICLE-TYPE-EBIKE u3)
(define-constant VEHICLE-TYPE-SKATEBOARD u4)

;; data vars
;;
(define-data-var next-vehicle-id uint u1)
(define-data-var next-ride-id uint u1)
(define-data-var platform-fee-percentage uint u5) ;; 5% platform fee

;; data maps
;;

;; Vehicle registry
(define-map vehicles
  { vehicle-id: uint }
  {
    owner: principal,
    vehicle-type: uint,
    rate-per-minute: uint,
    is-available: bool,
    location-lat: int,
    location-lon: int,
    total-rides: uint,
    total-revenue: uint
  }
)

;; Active rides
(define-map rides
  { ride-id: uint }
  {
    vehicle-id: uint,
    rider: principal,
    start-time: uint,
    end-time: (optional uint),
    start-lat: int,
    start-lon: int,
    end-lat: (optional int),
    end-lon: (optional int),
    duration-minutes: (optional uint),
    total-cost: (optional uint),
    is-active: bool
  }
)

;; Provider profiles
(define-map providers
  { provider: principal }
  {
    total-vehicles: uint,
    total-rides-provided: uint,
    total-revenue: uint,
    reputation-score: uint,
    is-active: bool
  }
)

;; Rider profiles
(define-map riders
  { rider: principal }
  {
    total-rides: uint,
    total-spent: uint,
    balance: uint
  }
)

;; Vehicle owner lookup
(define-map vehicle-owners
  { vehicle-id: uint }
  { owner: principal }
)

;; public functions
;;

;; Register a new vehicle
(define-public (register-vehicle (vehicle-type uint) (rate-per-minute uint) (location-lat int) (location-lon int))
  (let
    (
      (vehicle-id (var-get next-vehicle-id))
      (provider-data (default-to
        { total-vehicles: u0, total-rides-provided: u0, total-revenue: u0, reputation-score: u100, is-active: true }
        (map-get? providers { provider: tx-sender })
      ))
    )
    ;; Create vehicle entry
    (map-set vehicles
      { vehicle-id: vehicle-id }
      {
        owner: tx-sender,
        vehicle-type: vehicle-type,
        rate-per-minute: rate-per-minute,
        is-available: true,
        location-lat: location-lat,
        location-lon: location-lon,
        total-rides: u0,
        total-revenue: u0
      }
    )

    ;; Update vehicle owner lookup
    (map-set vehicle-owners
      { vehicle-id: vehicle-id }
      { owner: tx-sender }
    )

    ;; Update provider profile
    (map-set providers
      { provider: tx-sender }
      (merge provider-data {
        total-vehicles: (+ (get total-vehicles provider-data) u1),
        is-active: true
      })
    )

    ;; Increment vehicle ID
    (var-set next-vehicle-id (+ vehicle-id u1))

    (ok vehicle-id)
  )
)

;; Start a ride
(define-public (start-ride (vehicle-id uint) (start-lat int) (start-lon int))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
      (ride-id (var-get next-ride-id))
      (rider-data (default-to
        { total-rides: u0, total-spent: u0, balance: u0 }
        (map-get? riders { rider: tx-sender })
      ))
    )
    ;; Check vehicle is available
    (asserts! (get is-available vehicle) err-vehicle-unavailable)

    ;; Create ride entry
    (map-set rides
      { ride-id: ride-id }
      {
        vehicle-id: vehicle-id,
        rider: tx-sender,
        start-time: stacks-block-height,
        end-time: none,
        start-lat: start-lat,
        start-lon: start-lon,
        end-lat: none,
        end-lon: none,
        duration-minutes: none,
        total-cost: none,
        is-active: true
      }
    )

    ;; Mark vehicle as unavailable
    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle { is-available: false })
    )

    ;; Update rider profile
    (map-set riders
      { rider: tx-sender }
      rider-data
    )

    ;; Increment ride ID
    (var-set next-ride-id (+ ride-id u1))

    (ok ride-id)
  )
)

;; End a ride and process payment
(define-public (end-ride (ride-id uint) (end-lat int) (end-lon int) (duration-minutes uint))
  (let
    (
      (ride (unwrap! (map-get? rides { ride-id: ride-id }) err-not-found))
      (vehicle (unwrap! (map-get? vehicles { vehicle-id: (get vehicle-id ride) }) err-not-found))
      (total-cost (* (get rate-per-minute vehicle) duration-minutes))
      (platform-fee (/ (* total-cost (var-get platform-fee-percentage)) u100))
      (provider-payment (- total-cost platform-fee))
      (vehicle-owner (get owner vehicle))
      (rider-data (unwrap! (map-get? riders { rider: tx-sender }) err-not-found))
      (provider-data (unwrap! (map-get? providers { provider: vehicle-owner }) err-not-found))
    )
    ;; Verify ride is active and belongs to caller
    (asserts! (get is-active ride) err-ride-not-active)
    (asserts! (is-eq (get rider ride) tx-sender) err-unauthorized)

    ;; Check rider has sufficient balance
    (asserts! (>= (get balance rider-data) total-cost) err-insufficient-balance)

    ;; Update ride entry
    (map-set rides
      { ride-id: ride-id }
      (merge ride {
        end-time: (some stacks-block-height),
        end-lat: (some end-lat),
        end-lon: (some end-lon),
        duration-minutes: (some duration-minutes),
        total-cost: (some total-cost),
        is-active: false
      })
    )

    ;; Update vehicle availability and stats
    (map-set vehicles
      { vehicle-id: (get vehicle-id ride) }
      (merge vehicle {
        is-available: true,
        location-lat: end-lat,
        location-lon: end-lon,
        total-rides: (+ (get total-rides vehicle) u1),
        total-revenue: (+ (get total-revenue vehicle) provider-payment)
      })
    )

    ;; Update rider balance and stats
    (map-set riders
      { rider: tx-sender }
      {
        total-rides: (+ (get total-rides rider-data) u1),
        total-spent: (+ (get total-spent rider-data) total-cost),
        balance: (- (get balance rider-data) total-cost)
      }
    )

    ;; Update provider stats
    (map-set providers
      { provider: vehicle-owner }
      {
        total-vehicles: (get total-vehicles provider-data),
        total-rides-provided: (+ (get total-rides-provided provider-data) u1),
        total-revenue: (+ (get total-revenue provider-data) provider-payment),
        reputation-score: (get reputation-score provider-data),
        is-active: (get is-active provider-data)
      }
    )

    (ok { total-cost: total-cost, provider-payment: provider-payment, platform-fee: platform-fee })
  )
)

;; Add balance to rider account
(define-public (add-balance (amount uint))
  (let
    (
      (rider-data (default-to
        { total-rides: u0, total-spent: u0, balance: u0 }
        (map-get? riders { rider: tx-sender })
      ))
    )
    (asserts! (> amount u0) err-invalid-amount)

    (map-set riders
      { rider: tx-sender }
      (merge rider-data { balance: (+ (get balance rider-data) amount) })
    )

    (ok (+ (get balance rider-data) amount))
  )
)

;; Update vehicle availability
(define-public (update-vehicle-availability (vehicle-id uint) (is-available bool))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
    )
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)

    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle { is-available: is-available })
    )

    (ok true)
  )
)

;; Update vehicle location
(define-public (update-vehicle-location (vehicle-id uint) (location-lat int) (location-lon int))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
    )
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)

    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle {
        location-lat: location-lat,
        location-lon: location-lon
      })
    )

    (ok true)
  )
)

;; Update vehicle rate
(define-public (update-vehicle-rate (vehicle-id uint) (new-rate uint))
  (let
    (
      (vehicle (unwrap! (map-get? vehicles { vehicle-id: vehicle-id }) err-not-found))
    )
    (asserts! (is-eq (get owner vehicle) tx-sender) err-unauthorized)
    (asserts! (> new-rate u0) err-invalid-amount)

    (map-set vehicles
      { vehicle-id: vehicle-id }
      (merge vehicle { rate-per-minute: new-rate })
    )

    (ok true)
  )
)

;; Update platform fee (owner only)
(define-public (update-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u20) err-invalid-amount) ;; Max 20% fee

    (var-set platform-fee-percentage new-fee)

    (ok true)
  )
)

;; read only functions
;;

;; Get vehicle details
(define-read-only (get-vehicle (vehicle-id uint))
  (map-get? vehicles { vehicle-id: vehicle-id })
)

;; Get ride details
(define-read-only (get-ride (ride-id uint))
  (map-get? rides { ride-id: ride-id })
)

;; Get provider profile
(define-read-only (get-provider (provider principal))
  (map-get? providers { provider: provider })
)

;; Get rider profile
(define-read-only (get-rider (rider principal))
  (map-get? riders { rider: rider })
)

;; Get platform fee percentage
(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-percentage))
)

;; Get next vehicle ID
(define-read-only (get-next-vehicle-id)
  (ok (var-get next-vehicle-id))
)

;; Get next ride ID
(define-read-only (get-next-ride-id)
  (ok (var-get next-ride-id))
)

;; Check if vehicle is available
(define-read-only (is-vehicle-available (vehicle-id uint))
  (match (map-get? vehicles { vehicle-id: vehicle-id })
    vehicle (ok (get is-available vehicle))
    err-not-found
  )
)

;; private functions
;;
