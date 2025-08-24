
;; title: PlaylistVote
;; version: 1.0.0
;; summary: A voting system smart contract for collaborative music playlist creation
;; description: This contract allows users to create playlists, propose songs, vote on proposals, and manage collaborative music playlists

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-proposal-expired (err u106))
(define-constant err-insufficient-votes (err u107))

;; data vars
(define-data-var playlist-counter uint u0)
(define-data-var proposal-counter uint u0)

;; data maps

;; Playlists: playlist-id -> playlist data
(define-map playlists
  { playlist-id: uint }
  { 
    name: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    created-at: uint,
    is-active: bool,
    min-votes-required: uint
  }
)

;; Songs in playlists: (playlist-id, song-id) -> song data
(define-map playlist-songs
  { playlist-id: uint, song-id: uint }
  {
    title: (string-ascii 100),
    artist: (string-ascii 100),
    added-by: principal,
    added-at: uint,
    vote-count: uint
  }
)

;; Song proposals: proposal-id -> proposal data
(define-map song-proposals
  { proposal-id: uint }
  {
    playlist-id: uint,
    title: (string-ascii 100),
    artist: (string-ascii 100),
    proposed-by: principal,
    proposed-at: uint,
    votes-for: uint,
    votes-against: uint,
    expires-at: uint,
    is-executed: bool
  }
)

;; User votes on proposals: (proposal-id, voter) -> vote data
(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, voted-at: uint }
)

;; Playlist permissions: (playlist-id, user) -> permissions
(define-map playlist-permissions
  { playlist-id: uint, user: principal }
  { can-propose: bool, can-vote: bool, is-admin: bool }
)

;; Song counter for each playlist
(define-map playlist-song-counter
  { playlist-id: uint }
  { counter: uint }
)

;; public functions

;; Create a new playlist
(define-public (create-playlist (name (string-ascii 100)) (description (string-ascii 500)) (min-votes uint))
  (let
    (
      (playlist-id (+ (var-get playlist-counter) u1))
    )
    (asserts! (> (len name) u0) err-invalid-input)
    (asserts! (<= min-votes u100) err-invalid-input)
    
    ;; Store playlist data
    (map-set playlists
      { playlist-id: playlist-id }
      {
        name: name,
        description: description,
        creator: tx-sender,
        created-at: block-height,
        is-active: true,
        min-votes-required: (if (> min-votes u0) min-votes u1)
      }
    )
    
    ;; Set creator as admin
    (map-set playlist-permissions
      { playlist-id: playlist-id, user: tx-sender }
      { can-propose: true, can-vote: true, is-admin: true }
    )
    
    ;; Initialize song counter
    (map-set playlist-song-counter
      { playlist-id: playlist-id }
      { counter: u0 }
    )
    
    ;; Update playlist counter
    (var-set playlist-counter playlist-id)
    
    (ok playlist-id)
  )
)

;; Grant permissions to a user for a playlist
(define-public (grant-permissions (playlist-id uint) (user principal) (can-propose bool) (can-vote bool) (make-admin bool))
  (let
    (
      (playlist-data (unwrap! (map-get? playlists { playlist-id: playlist-id }) err-not-found))
      (caller-permissions (default-to { can-propose: false, can-vote: false, is-admin: false }
                                      (map-get? playlist-permissions { playlist-id: playlist-id, user: tx-sender })))
    )
    ;; Check if caller is playlist creator or admin
    (asserts! (or (is-eq tx-sender (get creator playlist-data))
                  (get is-admin caller-permissions)) err-unauthorized)
    
    (map-set playlist-permissions
      { playlist-id: playlist-id, user: user }
      { can-propose: can-propose, can-vote: can-vote, is-admin: make-admin }
    )
    
    (ok true)
  )
)

;; Propose a song to be added to a playlist
(define-public (propose-song (playlist-id uint) (title (string-ascii 100)) (artist (string-ascii 100)) (duration-blocks uint))
  (let
    (
      (proposal-id (+ (var-get proposal-counter) u1))
      (playlist-data (unwrap! (map-get? playlists { playlist-id: playlist-id }) err-not-found))
      (user-permissions (default-to { can-propose: false, can-vote: false, is-admin: false }
                                    (map-get? playlist-permissions { playlist-id: playlist-id, user: tx-sender })))
    )
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len artist) u0) err-invalid-input)
    (asserts! (get is-active playlist-data) err-not-found)
    (asserts! (get can-propose user-permissions) err-unauthorized)
    
    ;; Create proposal
    (map-set song-proposals
      { proposal-id: proposal-id }
      {
        playlist-id: playlist-id,
        title: title,
        artist: artist,
        proposed-by: tx-sender,
        proposed-at: block-height,
        votes-for: u0,
        votes-against: u0,
        expires-at: (+ block-height (if (> duration-blocks u0) duration-blocks u144)), ;; Default 144 blocks (~24 hours)
        is-executed: false
      }
    )
    
    (var-set proposal-counter proposal-id)
    
    (ok proposal-id)
  )
)

;; Vote on a song proposal
(define-public (vote-on-proposal (proposal-id uint) (vote bool))
  (let
    (
      (proposal-data (unwrap! (map-get? song-proposals { proposal-id: proposal-id }) err-not-found))
      (playlist-data (unwrap! (map-get? playlists { playlist-id: (get playlist-id proposal-data) }) err-not-found))
      (user-permissions (default-to { can-propose: false, can-vote: false, is-admin: false }
                                    (map-get? playlist-permissions { playlist-id: (get playlist-id proposal-data), user: tx-sender })))
      (existing-vote (map-get? proposal-votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    (asserts! (get is-active playlist-data) err-not-found)
    (asserts! (get can-vote user-permissions) err-unauthorized)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (< block-height (get expires-at proposal-data)) err-proposal-expired)
    (asserts! (not (get is-executed proposal-data)) err-proposal-expired)
    
    ;; Record the vote
    (map-set proposal-votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote, voted-at: block-height }
    )
    
    ;; Update vote counts
    (if vote
      (map-set song-proposals
        { proposal-id: proposal-id }
        (merge proposal-data { votes-for: (+ (get votes-for proposal-data) u1) })
      )
      (map-set song-proposals
        { proposal-id: proposal-id }
        (merge proposal-data { votes-against: (+ (get votes-against proposal-data) u1) })
      )
    )
    
    (ok true)
  )
)

;; Execute a successful proposal (add song to playlist)
(define-public (execute-proposal (proposal-id uint))
  (let
    (
      (proposal-data (unwrap! (map-get? song-proposals { proposal-id: proposal-id }) err-not-found))
      (playlist-data (unwrap! (map-get? playlists { playlist-id: (get playlist-id proposal-data) }) err-not-found))
      (song-counter-data (unwrap! (map-get? playlist-song-counter { playlist-id: (get playlist-id proposal-data) }) err-not-found))
      (new-song-id (+ (get counter song-counter-data) u1))
      (user-permissions (default-to { can-propose: false, can-vote: false, is-admin: false }
                                    (map-get? playlist-permissions { playlist-id: (get playlist-id proposal-data), user: tx-sender })))
    )
    (asserts! (get is-active playlist-data) err-not-found)
    (asserts! (or (get is-admin user-permissions) (is-eq tx-sender (get proposed-by proposal-data))) err-unauthorized)
    (asserts! (not (get is-executed proposal-data)) err-already-exists)
    (asserts! (>= (get votes-for proposal-data) (get min-votes-required playlist-data)) err-insufficient-votes)
    (asserts! (> (get votes-for proposal-data) (get votes-against proposal-data)) err-insufficient-votes)
    
    ;; Add song to playlist
    (map-set playlist-songs
      { playlist-id: (get playlist-id proposal-data), song-id: new-song-id }
      {
        title: (get title proposal-data),
        artist: (get artist proposal-data),
        added-by: (get proposed-by proposal-data),
        added-at: block-height,
        vote-count: (get votes-for proposal-data)
      }
    )
    
    ;; Update song counter
    (map-set playlist-song-counter
      { playlist-id: (get playlist-id proposal-data) }
      { counter: new-song-id }
    )
    
    ;; Mark proposal as executed
    (map-set song-proposals
      { proposal-id: proposal-id }
      (merge proposal-data { is-executed: true })
    )
    
    (ok new-song-id)
  )
)

;; read only functions

;; Get playlist information
(define-read-only (get-playlist (playlist-id uint))
  (map-get? playlists { playlist-id: playlist-id })
)

;; Get song from playlist
(define-read-only (get-playlist-song (playlist-id uint) (song-id uint))
  (map-get? playlist-songs { playlist-id: playlist-id, song-id: song-id })
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? song-proposals { proposal-id: proposal-id })
)

;; Get user's vote on a proposal
(define-read-only (get-user-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

;; Get user permissions for a playlist
(define-read-only (get-user-permissions (playlist-id uint) (user principal))
  (map-get? playlist-permissions { playlist-id: playlist-id, user: user })
)

;; Get current counters
(define-read-only (get-playlist-counter)
  (var-get playlist-counter)
)

(define-read-only (get-proposal-counter)
  (var-get proposal-counter)
)

(define-read-only (get-playlist-song-count (playlist-id uint))
  (match (map-get? playlist-song-counter { playlist-id: playlist-id })
    counter-data (get counter counter-data)
    u0
  )
)

;; Check if proposal can be executed
(define-read-only (can-execute-proposal (proposal-id uint))
  (match (map-get? song-proposals { proposal-id: proposal-id })
    proposal-data 
      (match (map-get? playlists { playlist-id: (get playlist-id proposal-data) })
        playlist-data
          {
            can-execute: (and
              (not (get is-executed proposal-data))
              (>= (get votes-for proposal-data) (get min-votes-required playlist-data))
              (> (get votes-for proposal-data) (get votes-against proposal-data))
              (get is-active playlist-data)
            ),
            votes-for: (get votes-for proposal-data),
            votes-against: (get votes-against proposal-data),
            min-votes-required: (get min-votes-required playlist-data),
            expires-at: (get expires-at proposal-data),
            is-executed: (get is-executed proposal-data)
          }
        { can-execute: false, votes-for: u0, votes-against: u0, min-votes-required: u0, expires-at: u0, is-executed: false }
      )
    { can-execute: false, votes-for: u0, votes-against: u0, min-votes-required: u0, expires-at: u0, is-executed: false }
  )
)
