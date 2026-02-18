;; title: distraction-cascade-genealogy
;; version: 1.0.0
;; summary: Maps the complete family tree of task distractions
;; description: Tracks how tasks branch into increasingly distant subtasks with hierarchical relationships

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u200))
(define-constant ERR_NODE_NOT_FOUND (err u201))
(define-constant ERR_PARENT_NOT_FOUND (err u202))
(define-constant ERR_INVALID_DEPTH (err u203))
(define-constant ERR_MAX_DEPTH_EXCEEDED (err u204))
(define-constant ERR_INVALID_NODE_ID (err u205))
(define-constant ERR_CIRCULAR_REFERENCE (err u206))
(define-constant ERR_NODE_ALREADY_EXISTS (err u207))
(define-constant MAX_DISTRACTION_DEPTH u20)
(define-constant MAX_CHILDREN_PER_NODE u50)

;; Node status constants
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_RESOLVED u2)
(define-constant STATUS_ABANDONED u3)

;; Data Variables
(define-data-var node-counter uint u0)
(define-data-var total-nodes-created uint u0)
(define-data-var max-depth-reached uint u0)
(define-data-var total-trees uint u0)

;; Data Maps
(define-map distraction-nodes
  uint
  {
    task-description: (string-utf8 256),
    parent-id: (optional uint),
    depth-level: uint,
    creator: principal,
    created-at: uint,
    status: uint,
    child-count: uint,
    notes: (string-utf8 512)
  }
)

(define-map node-children
  uint
  (list 50 uint)
)

(define-map user-nodes
  principal
  (list 100 uint)
)

(define-map tree-roots
  uint
  {
    root-node-id: uint,
    total-nodes: uint,
    max-depth: uint,
    creator: principal
  }
)

(define-map node-metadata
  uint
  {
    original-task: (string-utf8 256),
    time-to-distraction: uint,
    complexity-score: uint
  }
)

;; Private Functions

(define-private (is-node-owner (node-id uint) (caller principal))
  (match (map-get? distraction-nodes node-id)
    node (is-eq (get creator node) caller)
    false
  )
)

(define-private (calculate-depth (parent-id (optional uint)))
  (match parent-id
    pid
      (match (map-get? distraction-nodes pid)
        parent-node (+ (get depth-level parent-node) u1)
        u0
      )
    u0
  )
)

(define-private (validate-depth (depth uint))
  (<= depth MAX_DISTRACTION_DEPTH)
)

(define-private (add-child-to-parent (parent-id uint) (child-id uint))
  (let
    (
      (current-children (default-to (list) (map-get? node-children parent-id)))
      (parent-node (unwrap! (map-get? distraction-nodes parent-id) false))
    )
    (map-set node-children parent-id 
      (unwrap-panic (as-max-len? (append current-children child-id) u50)))
    (map-set distraction-nodes parent-id
      (merge parent-node { child-count: (+ (get child-count parent-node) u1) })
    )
    true
  )
)

(define-private (add-node-to-user-list (user principal) (node-id uint))
  (let
    (
      (current-list (default-to (list) (map-get? user-nodes user)))
    )
    (map-set user-nodes user (unwrap-panic (as-max-len? (append current-list node-id) u100)))
  )
)

(define-private (update-max-depth (depth uint))
  (if (> depth (var-get max-depth-reached))
    (var-set max-depth-reached depth)
    false
  )
)

;; Public Functions

(define-public (create-root-node (task-description (string-utf8 256)) (notes (string-utf8 512)))
  (let
    (
      (new-node-id (+ (var-get node-counter) u1))
    )
    (asserts! (> (len task-description) u0) ERR_INVALID_NODE_ID)
    
    (map-set distraction-nodes new-node-id
      {
        task-description: task-description,
        parent-id: none,
        depth-level: u0,
        creator: tx-sender,
        created-at: stacks-block-height,
        status: STATUS_ACTIVE,
        child-count: u0,
        notes: notes
      }
    )
    
    (map-set tree-roots new-node-id
      {
        root-node-id: new-node-id,
        total-nodes: u1,
        max-depth: u0,
        creator: tx-sender
      }
    )
    
    (add-node-to-user-list tx-sender new-node-id)
    (var-set node-counter new-node-id)
    (var-set total-nodes-created (+ (var-get total-nodes-created) u1))
    (var-set total-trees (+ (var-get total-trees) u1))
    (ok new-node-id)
  )
)

(define-public (add-distraction 
    (task-description (string-utf8 256)) 
    (parent-id uint)
    (notes (string-utf8 512))
  )
  (let
    (
      (new-node-id (+ (var-get node-counter) u1))
      (parent-node (unwrap! (map-get? distraction-nodes parent-id) ERR_PARENT_NOT_FOUND))
      (new-depth (calculate-depth (some parent-id)))
    )
    (asserts! (> (len task-description) u0) ERR_INVALID_NODE_ID)
    (asserts! (validate-depth new-depth) ERR_MAX_DEPTH_EXCEEDED)
    
    (map-set distraction-nodes new-node-id
      {
        task-description: task-description,
        parent-id: (some parent-id),
        depth-level: new-depth,
        creator: tx-sender,
        created-at: stacks-block-height,
        status: STATUS_ACTIVE,
        child-count: u0,
        notes: notes
      }
    )
    
    (add-child-to-parent parent-id new-node-id)
    (add-node-to-user-list tx-sender new-node-id)
    (update-max-depth new-depth)
    (var-set node-counter new-node-id)
    (var-set total-nodes-created (+ (var-get total-nodes-created) u1))
    (ok new-node-id)
  )
)

(define-public (resolve-distraction (node-id uint))
  (let
    (
      (node (unwrap! (map-get? distraction-nodes node-id) ERR_NODE_NOT_FOUND))
    )
    (asserts! (is-node-owner node-id tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status node) STATUS_ACTIVE) ERR_INVALID_DEPTH)
    
    (map-set distraction-nodes node-id
      (merge node { status: STATUS_RESOLVED })
    )
    (ok true)
  )
)

(define-public (abandon-distraction (node-id uint))
  (let
    (
      (node (unwrap! (map-get? distraction-nodes node-id) ERR_NODE_NOT_FOUND))
    )
    (asserts! (is-node-owner node-id tx-sender) ERR_UNAUTHORIZED)
    
    (map-set distraction-nodes node-id
      (merge node { status: STATUS_ABANDONED })
    )
    (ok true)
  )
)

(define-public (update-node-metadata
    (node-id uint)
    (original-task (string-utf8 256))
    (time-to-distraction uint)
    (complexity-score uint)
  )
  (let
    (
      (node (unwrap! (map-get? distraction-nodes node-id) ERR_NODE_NOT_FOUND))
    )
    (asserts! (is-node-owner node-id tx-sender) ERR_UNAUTHORIZED)
    
    (map-set node-metadata node-id
      {
        original-task: original-task,
        time-to-distraction: time-to-distraction,
        complexity-score: complexity-score
      }
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-node (node-id uint))
  (ok (map-get? distraction-nodes node-id))
)

(define-read-only (get-node-children (node-id uint))
  (ok (map-get? node-children node-id))
)

(define-read-only (get-distraction-depth (node-id uint))
  (match (map-get? distraction-nodes node-id)
    node (ok (get depth-level node))
    ERR_NODE_NOT_FOUND
  )
)

(define-read-only (get-parent-node (node-id uint))
  (match (map-get? distraction-nodes node-id)
    node (ok (get parent-id node))
    ERR_NODE_NOT_FOUND
  )
)

(define-read-only (get-user-nodes (user principal))
  (ok (map-get? user-nodes user))
)

(define-read-only (get-node-count)
  (ok (var-get node-counter))
)

(define-read-only (get-statistics)
  (ok {
    total-nodes: (var-get total-nodes-created),
    max-depth-reached: (var-get max-depth-reached),
    total-trees: (var-get total-trees),
    current-nodes: (var-get node-counter)
  })
)

(define-read-only (get-tree-info (root-id uint))
  (ok (map-get? tree-roots root-id))
)

(define-read-only (get-node-metadata (node-id uint))
  (ok (map-get? node-metadata node-id))
)

(define-read-only (count-descendants (node-id uint))
  (match (map-get? node-children node-id)
    children
      (ok (len children))
    (ok u0)
  )
)

