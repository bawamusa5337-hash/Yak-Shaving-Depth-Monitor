;; title: original-task-memory-loss-timer
;; version: 1.0.0
;; summary: Tracks the duration until developers lose sight of their initial objective
;; description: Monitors task initiation, memory check-ins, and time-to-forgetfulness metrics

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_TASK_NOT_FOUND (err u101))
(define-constant ERR_TASK_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_STATUS (err u103))
(define-constant ERR_INVALID_TASK_ID (err u104))
(define-constant ERR_TASK_ALREADY_COMPLETED (err u105))
(define-constant ERR_TASK_FORGOTTEN (err u106))
(define-constant MEMORY_THRESHOLD_BLOCKS u144) ;; ~24 hours on Stacks (10 min blocks)

;; Status codes
(define-constant STATUS_ACTIVE u1)
(define-constant STATUS_COMPLETED u2)
(define-constant STATUS_FORGOTTEN u3)
(define-constant STATUS_PAUSED u4)

;; Data Variables
(define-data-var task-counter uint u0)
(define-data-var total-tasks-created uint u0)
(define-data-var total-tasks-completed uint u0)
(define-data-var total-tasks-forgotten uint u0)

;; Data Maps
(define-map tasks
  uint
  {
    description: (string-utf8 256),
    start-block: uint,
    last-check-block: uint,
    completion-block: (optional uint),
    status: uint,
    owner: principal,
    check-in-count: uint,
    notes: (string-utf8 512)
  }
)

(define-map user-tasks
  principal
  (list 100 uint)
)

(define-map task-history
  { task-id: uint, event-type: (string-ascii 20) }
  {
    block-height: uint,
    details: (string-utf8 256)
  }
)

;; Private Functions

(define-private (is-task-owner (task-id uint) (caller principal))
  (match (map-get? tasks task-id)
    task (is-eq (get owner task) caller)
    false
  )
)

(define-private (calculate-elapsed-blocks (start-block uint))
  (- stacks-block-height start-block)
)

(define-private (is-memory-threshold-exceeded (task-id uint))
  (match (map-get? tasks task-id)
    task
      (let ((elapsed (calculate-elapsed-blocks (get last-check-block task))))
        (>= elapsed MEMORY_THRESHOLD_BLOCKS)
      )
    false
  )
)

(define-private (add-task-to-user-list (user principal) (task-id uint))
  (let
    (
      (current-list (default-to (list) (map-get? user-tasks user)))
    )
    (map-set user-tasks user (unwrap-panic (as-max-len? (append current-list task-id) u100)))
  )
)

(define-private (record-event (task-id uint) (event-type (string-ascii 20)) (details (string-utf8 256)))
  (map-set task-history
    { task-id: task-id, event-type: event-type }
    {
      block-height: stacks-block-height,
      details: details
    }
  )
)

;; Public Functions

(define-public (start-task (description (string-utf8 256)) (notes (string-utf8 512)))
  (let
    (
      (new-task-id (+ (var-get task-counter) u1))
    )
    (asserts! (> (len description) u0) ERR_INVALID_TASK_ID)
    (map-set tasks new-task-id
      {
        description: description,
        start-block: stacks-block-height,
        last-check-block: stacks-block-height,
        completion-block: none,
        status: STATUS_ACTIVE,
        owner: tx-sender,
        check-in-count: u0,
        notes: notes
      }
    )
    (add-task-to-user-list tx-sender new-task-id)
    (record-event new-task-id "TASK_STARTED" description)
    (var-set task-counter new-task-id)
    (var-set total-tasks-created (+ (var-get total-tasks-created) u1))
    (ok new-task-id)
  )
)

(define-public (check-in (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks task-id) ERR_TASK_NOT_FOUND))
    )
    (asserts! (is-task-owner task-id tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status task) STATUS_ACTIVE) ERR_INVALID_STATUS)
    
    (map-set tasks task-id
      (merge task
        {
          last-check-block: stacks-block-height,
          check-in-count: (+ (get check-in-count task) u1)
        }
      )
    )
    (record-event task-id "CHECK_IN" u"Task checked in")
    (ok true)
  )
)

(define-public (complete-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks task-id) ERR_TASK_NOT_FOUND))
    )
    (asserts! (is-task-owner task-id tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status task) STATUS_ACTIVE) ERR_TASK_ALREADY_COMPLETED)
    
    (map-set tasks task-id
      (merge task
        {
          completion-block: (some stacks-block-height),
          status: STATUS_COMPLETED
        }
      )
    )
    (record-event task-id "TASK_COMPLETED" u"Task successfully completed")
    (var-set total-tasks-completed (+ (var-get total-tasks-completed) u1))
    (ok true)
  )
)

(define-public (mark-as-forgotten (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks task-id) ERR_TASK_NOT_FOUND))
    )
    (asserts! (is-task-owner task-id tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status task) STATUS_ACTIVE) ERR_INVALID_STATUS)
    
    (map-set tasks task-id
      (merge task { status: STATUS_FORGOTTEN })
    )
    (record-event task-id "TASK_FORGOTTEN" u"Task marked as forgotten")
    (var-set total-tasks-forgotten (+ (var-get total-tasks-forgotten) u1))
    (ok true)
  )
)

(define-public (pause-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks task-id) ERR_TASK_NOT_FOUND))
    )
    (asserts! (is-task-owner task-id tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status task) STATUS_ACTIVE) ERR_INVALID_STATUS)
    
    (map-set tasks task-id
      (merge task { status: STATUS_PAUSED })
    )
    (record-event task-id "TASK_PAUSED" u"Task paused")
    (ok true)
  )
)

(define-public (resume-task (task-id uint))
  (let
    (
      (task (unwrap! (map-get? tasks task-id) ERR_TASK_NOT_FOUND))
    )
    (asserts! (is-task-owner task-id tx-sender) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get status task) STATUS_PAUSED) ERR_INVALID_STATUS)
    
    (map-set tasks task-id
      (merge task
        {
          status: STATUS_ACTIVE,
          last-check-block: stacks-block-height
        }
      )
    )
    (record-event task-id "TASK_RESUMED" u"Task resumed")
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-task (task-id uint))
  (ok (map-get? tasks task-id))
)

(define-read-only (get-time-elapsed (task-id uint))
  (match (map-get? tasks task-id)
    task
      (ok (calculate-elapsed-blocks (get start-block task)))
    ERR_TASK_NOT_FOUND
  )
)

(define-read-only (get-time-since-last-check (task-id uint))
  (match (map-get? tasks task-id)
    task
      (ok (calculate-elapsed-blocks (get last-check-block task)))
    ERR_TASK_NOT_FOUND
  )
)

(define-read-only (is-memory-lost (task-id uint))
  (ok (is-memory-threshold-exceeded task-id))
)

(define-read-only (get-user-tasks (user principal))
  (ok (map-get? user-tasks user))
)

(define-read-only (get-task-count)
  (ok (var-get task-counter))
)

(define-read-only (get-statistics)
  (ok {
    total-created: (var-get total-tasks-created),
    total-completed: (var-get total-tasks-completed),
    total-forgotten: (var-get total-tasks-forgotten),
    current-active: (- (var-get total-tasks-created) 
                      (+ (var-get total-tasks-completed) (var-get total-tasks-forgotten)))
  })
)

(define-read-only (get-event (task-id uint) (event-type (string-ascii 20)))
  (ok (map-get? task-history { task-id: task-id, event-type: event-type }))
)

