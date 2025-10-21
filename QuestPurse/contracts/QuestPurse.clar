;; QuestPurse - Tournament Prize Distribution Protocol
;; Manages prize pools for competitive gaming events

(define-constant ERR-NO-PERMISSION (err u600))
(define-constant ERR-BAD-INPUT (err u601))
(define-constant ERR-RANK-OVERFLOW (err u602))
(define-constant ERR-EMPTY-PURSE (err u603))
(define-constant ERR-INVALID-PRIZE-SHARE (err u604))

(define-constant TOURNAMENT-HOST tx-sender)
(define-constant MAX-RANKING-TIERS u8)

(define-map prize-rankings
  { rank-id: uint }
  {
    champion: principal,
    prize-share: uint,
    prize-cap: uint,
    total-winnings: uint,
    eligible: bool
  }
)

(define-data-var rank-count uint u0)
(define-data-var prize-purse uint u0)
(define-data-var total-prizes uint u0)
(define-data-var tournament-id uint u0)

(define-private (validate-share (share uint))
  (and (> share u0) (<= share u10000))
)

(define-read-only (get-ranking (rank-id uint))
  (map-get? prize-rankings { rank-id: rank-id })
)

(define-private (compute-prize (rank-id uint) (purse-total uint))
  (match (map-get? prize-rankings { rank-id: rank-id })
    ranking
    (let
      (
        (share (get prize-share ranking))
        (cap (get prize-cap ranking))
        (prize (/ (* purse-total share) u10000))
      )
      (if (> prize cap) cap prize)
    )
    u0
  )
)

(define-private (award-champion (rank-id uint) (purse-total uint))
  (match (map-get? prize-rankings { rank-id: rank-id })
    ranking
    (let
      (
        (champion (get champion ranking))
        (winnings (get total-winnings ranking))
        (prize (compute-prize rank-id purse-total))
      )
      (if (and (get eligible ranking) (> prize u0))
        (begin
          (map-set prize-rankings
            { rank-id: rank-id }
            (merge ranking { total-winnings: (+ winnings prize) })
          )
          (match (as-contract (stx-transfer? prize tx-sender champion))
            success (ok prize)
            error (err error)
          )
        )
        (ok u0)
      )
    )
    (ok u0)
  )
)

(define-private (distribute-prizes (purse-total uint))
  (let ((ranks (var-get rank-count)))
    (begin
      (if (> ranks u0) (try! (award-champion u1 purse-total)) u0)
      (if (> ranks u1) (try! (award-champion u2 purse-total)) u0)
      (if (> ranks u2) (try! (award-champion u3 purse-total)) u0)
      (if (> ranks u3) (try! (award-champion u4 purse-total)) u0)
      (if (> ranks u4) (try! (award-champion u5 purse-total)) u0)
      (if (> ranks u5) (try! (award-champion u6 purse-total)) u0)
      (if (> ranks u6) (try! (award-champion u7 purse-total)) u0)
      (if (> ranks u7) (try! (award-champion u8 purse-total)) u0)
      (ok true)
    )
  )
)

(define-public (register-winner (champion principal) (prize-share uint) (prize-cap uint))
  (let
    (
      (current (var-get rank-count))
      (new-rank (+ current u1))
    )
    (asserts! (is-eq tx-sender TOURNAMENT-HOST) ERR-NO-PERMISSION)
    (asserts! (< current MAX-RANKING-TIERS) ERR-RANK-OVERFLOW)
    (asserts! (validate-share prize-share) ERR-INVALID-PRIZE-SHARE)
    (asserts! (> prize-cap u0) ERR-BAD-INPUT)
    
    (map-set prize-rankings
      { rank-id: new-rank }
      {
        champion: champion,
        prize-share: prize-share,
        prize-cap: prize-cap,
        total-winnings: u0,
        eligible: true
      }
    )
    
    (var-set rank-count new-rank)
    (ok new-rank)
  )
)

(define-public (update-eligibility (rank-id uint) (eligible bool))
  (match (map-get? prize-rankings { rank-id: rank-id })
    ranking
    (begin
      (asserts! (is-eq tx-sender TOURNAMENT-HOST) ERR-NO-PERMISSION)
      (map-set prize-rankings
        { rank-id: rank-id }
        (merge ranking { eligible: eligible })
      )
      (ok true)
    )
    ERR-BAD-INPUT
  )
)

(define-public (add-to-purse (amount uint))
  (begin
    (asserts! (> amount u0) ERR-BAD-INPUT)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set total-prizes (+ (var-get total-prizes) amount))
    (var-set prize-purse (+ (var-get prize-purse) amount))
    (ok amount)
  )
)

(define-public (award-prizes)
  (let
    (
      (purse (var-get prize-purse))
      (event-id (+ (var-get tournament-id) u1))
    )
    (asserts! (> purse u0) ERR-EMPTY-PURSE)
    (try! (distribute-prizes purse))
    (var-set tournament-id event-id)
    (var-set prize-purse u0)
    (ok event-id)
  )
)

(define-read-only (tournament-stats)
  {
    winners: (var-get rank-count),
    total-prizes: (var-get total-prizes),
    prize-purse: (var-get prize-purse),
    tournament-id: (var-get tournament-id)
  }
)

(define-read-only (all-rankings)
  (map get-ranking (list u1 u2 u3 u4 u5 u6 u7 u8))
)