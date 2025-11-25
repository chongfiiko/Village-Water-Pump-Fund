(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-EXISTS (err u101))
(define-constant ERR-NOT-FOUND (err u102))
(define-constant ERR-INITIALIZED (err u103))

(define-data-var registry-owner (optional principal) none)

(define-map villages
  (string-ascii 50)
  {
    owner: principal,
    region: (string-ascii 50),
    verified: bool,
  }
)

(define-read-only (get-owner)
  (var-get registry-owner)
)

(define-read-only (get-village (village-name (string-ascii 50)))
  (map-get? villages village-name)
)

(define-public (init (admin principal))
  (begin
    (asserts! (is-none (var-get registry-owner)) ERR-INITIALIZED)
    (var-set registry-owner (some admin))
    (ok true)
  )
)

(define-public (register-village
    (village-name (string-ascii 50))
    (region (string-ascii 50))
  )
  (begin
    (asserts! (is-none (map-get? villages village-name)) ERR-ALREADY-EXISTS)
    (map-set villages village-name {
      owner: tx-sender,
      region: region,
      verified: false,
    })
    (ok true)
  )
)

(define-public (transfer-village-ownership
    (village-name (string-ascii 50))
    (new-owner principal)
  )
  (let ((v (unwrap! (map-get? villages village-name) ERR-NOT-FOUND)))
    (asserts! (is-eq tx-sender (get owner v)) ERR-NOT-AUTHORIZED)
    (map-set villages village-name {
      owner: new-owner,
      region: (get region v),
      verified: (get verified v),
    })
    (ok true)
  )
)

(define-public (set-verified
    (village-name (string-ascii 50))
    (flag bool)
  )
  (let (
      (admin (unwrap! (var-get registry-owner) ERR-NOT-AUTHORIZED))
      (v (unwrap! (map-get? villages village-name) ERR-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender admin) ERR-NOT-AUTHORIZED)
    (map-set villages village-name {
      owner: (get owner v),
      region: (get region v),
      verified: flag,
    })
    (ok true)
  )
)
