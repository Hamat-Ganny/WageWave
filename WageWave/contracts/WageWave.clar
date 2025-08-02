;; WageWave - Decentralized Payroll Management System
;; A smart contract for managing employee wages, payments, and payroll operations

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_EMPLOYEE_NOT_FOUND (err u101))
(define-constant ERR_EMPLOYEE_ALREADY_EXISTS (err u102))
(define-constant ERR_INSUFFICIENT_BALANCE (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_PAYMENT_ALREADY_PROCESSED (err u105))
(define-constant ERR_INVALID_PERIOD (err u106))

;; Data Variables
(define-data-var contract-balance uint u0)
(define-data-var total-employees uint u0)
(define-data-var current-pay-period uint u0)

;; Data Maps
(define-map employees
  { employee-address: principal }
  {
    hourly-rate: uint,
    hours-worked: uint,
    total-earned: uint,
    active: bool,
    department: (string-ascii 50),
    hire-date: uint
  }
)

(define-map pay-periods
  { period-id: uint }
  {
    start-block: uint,
    end-block: uint,
    total-payroll: uint,
    processed: bool
  }
)

(define-map employee-payments
  { employee-address: principal, period-id: uint }
  {
    amount: uint,
    paid: bool,
    pay-date: uint
  }
)

(define-map authorized-managers
  { manager-address: principal }
  { authorized: bool }
)

;; Authorization Functions
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (is-authorized-manager)
  (or 
    (is-contract-owner)
    (default-to false (get authorized (map-get? authorized-managers { manager-address: tx-sender })))
  )
)

;; Public Functions

;; Add a new manager (only contract owner)
(define-public (add-manager (manager principal))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (ok (map-set authorized-managers 
      { manager-address: manager }
      { authorized: true }
    ))
  )
)

;; Remove a manager (only contract owner)
(define-public (remove-manager (manager principal))
  (begin
    (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
    (ok (map-delete authorized-managers { manager-address: manager }))
  )
)

;; Add a new employee
(define-public (add-employee 
  (employee-address principal) 
  (hourly-rate uint) 
  (department (string-ascii 50)))
  (begin
    (asserts! (is-authorized-manager) ERR_UNAUTHORIZED)
    (asserts! (> hourly-rate u0) ERR_INVALID_AMOUNT)
    (asserts! (is-none (map-get? employees { employee-address: employee-address })) ERR_EMPLOYEE_ALREADY_EXISTS)
    
    (map-set employees
      { employee-address: employee-address }
      {
        hourly-rate: hourly-rate,
        hours-worked: u0,
        total-earned: u0,
        active: true,
        department: department,
        hire-date: stacks-block-height
      }
    )
    
    (var-set total-employees (+ (var-get total-employees) u1))
    (ok true)
  )
)

;; Update employee hourly rate
(define-public (update-hourly-rate (employee-address principal) (new-rate uint))
  (let ((employee-data (unwrap! (map-get? employees { employee-address: employee-address }) ERR_EMPLOYEE_NOT_FOUND)))
    (asserts! (is-authorized-manager) ERR_UNAUTHORIZED)
    (asserts! (> new-rate u0) ERR_INVALID_AMOUNT)
    (asserts! (get active employee-data) ERR_EMPLOYEE_NOT_FOUND)
    
    (ok (map-set employees
      { employee-address: employee-address }
      (merge employee-data { hourly-rate: new-rate })
    ))
  )
)

;; Record hours worked for an employee
(define-public (record-hours (employee-address principal) (hours uint))
  (let ((employee-data (unwrap! (map-get? employees { employee-address: employee-address }) ERR_EMPLOYEE_NOT_FOUND)))
    (asserts! (is-authorized-manager) ERR_UNAUTHORIZED)
    (asserts! (get active employee-data) ERR_EMPLOYEE_NOT_FOUND)
    
    (ok (map-set employees
      { employee-address: employee-address }
      (merge employee-data { 
        hours-worked: (+ (get hours-worked employee-data) hours)
      })
    ))
  )
)

;; Start a new pay period
(define-public (start-pay-period)
  (let ((new-period-id (+ (var-get current-pay-period) u1)))
    (asserts! (is-authorized-manager) ERR_UNAUTHORIZED)
    
    (map-set pay-periods
      { period-id: new-period-id }
      {
        start-block: stacks-block-height,
        end-block: u0,
        total-payroll: u0,
        processed: false
      }
    )
    
    (var-set current-pay-period new-period-id)
    (ok new-period-id)
  )
)

;; End current pay period and calculate payroll
(define-public (end-pay-period)
  (let (
    (current-period (var-get current-pay-period))
    (period-data (unwrap! (map-get? pay-periods { period-id: current-period }) ERR_INVALID_PERIOD))
  )
    (asserts! (is-authorized-manager) ERR_UNAUTHORIZED)
    (asserts! (is-eq (get end-block period-data) u0) ERR_INVALID_PERIOD)
    
    (ok (map-set pay-periods
      { period-id: current-period }
      (merge period-data {         end-block: stacks-block-height })
    ))
  )
)

;; Calculate employee wages for current period
(define-public (calculate-wages (employee-address principal))
  (let (
    (employee-data (unwrap! (map-get? employees { employee-address: employee-address }) ERR_EMPLOYEE_NOT_FOUND))
    (current-period (var-get current-pay-period))
    (wage-amount (* (get hourly-rate employee-data) (get hours-worked employee-data)))
  )
    (asserts! (is-authorized-manager) ERR_UNAUTHORIZED)
    (asserts! (get active employee-data) ERR_EMPLOYEE_NOT_FOUND)
    (asserts! (> current-period u0) ERR_INVALID_PERIOD)
    
    (map-set employee-payments
      { employee-address: employee-address, period-id: current-period }
      {
        amount: wage-amount,
        paid: false,
        pay-date: u0
      }
    )
    
    ;; Reset hours worked for next period
    (map-set employees
      { employee-address: employee-address }
      (merge employee-data { hours-worked: u0 })
    )
    
    (ok wage-amount)
  )
)

;; Fund the contract with STX
(define-public (fund-contract (amount uint))
  (begin
    (asserts! (is-authorized-manager) ERR_UNAUTHORIZED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (var-set contract-balance (+ (var-get contract-balance) amount))
    (ok true)
  )
)

;; Pay employee wages
(define-public (pay-employee (employee-address principal) (period-id uint))
  (let (
    (payment-data (unwrap! (map-get? employee-payments { employee-address: employee-address, period-id: period-id }) ERR_EMPLOYEE_NOT_FOUND))
    (employee-data (unwrap! (map-get? employees { employee-address: employee-address }) ERR_EMPLOYEE_NOT_FOUND))
    (payment-amount (get amount payment-data))
  )
    (asserts! (is-authorized-manager) ERR_UNAUTHORIZED)
    (asserts! (not (get paid payment-data)) ERR_PAYMENT_ALREADY_PROCESSED)
    (asserts! (>= (var-get contract-balance) payment-amount) ERR_INSUFFICIENT_BALANCE)
    
    ;; Transfer STX to employee
    (try! (as-contract (stx-transfer? payment-amount tx-sender employee-address)))
    
    ;; Update payment record
    (map-set employee-payments
      { employee-address: employee-address, period-id: period-id }
      (merge payment-data { 
        paid: true,
        pay-date: stacks-block-height
      })
    )
    
    ;; Update employee total earned
    (map-set employees
      { employee-address: employee-address }
      (merge employee-data { 
        total-earned: (+ (get total-earned employee-data) payment-amount)
      })
    )
    
    ;; Update contract balance
    (var-set contract-balance (- (var-get contract-balance) payment-amount))
    
    (ok payment-amount)
  )
)

;; Deactivate an employee
(define-public (deactivate-employee (employee-address principal))
  (let ((employee-data (unwrap! (map-get? employees { employee-address: employee-address }) ERR_EMPLOYEE_NOT_FOUND)))
    (asserts! (is-authorized-manager) ERR_UNAUTHORIZED)
    (asserts! (get active employee-data) ERR_EMPLOYEE_NOT_FOUND)
    
    (ok (map-set employees
      { employee-address: employee-address }
      (merge employee-data { active: false })
    ))
  )
)

;; Read-only Functions

;; Get employee information
(define-read-only (get-employee (employee-address principal))
  (map-get? employees { employee-address: employee-address })
)

;; Get payment information
(define-read-only (get-payment (employee-address principal) (period-id uint))
  (map-get? employee-payments { employee-address: employee-address, period-id: period-id })
)

;; Get pay period information
(define-read-only (get-pay-period (period-id uint))
  (map-get? pay-periods { period-id: period-id })
)

;; Get contract balance
(define-read-only (get-contract-balance)
  (var-get contract-balance)
)

;; Get total employees
(define-read-only (get-total-employees)
  (var-get total-employees)
)

;; Get current pay period
(define-read-only (get-current-pay-period)
  (var-get current-pay-period)
)

;; Check if address is authorized manager
(define-read-only (is-manager (address principal))
  (or 
    (is-eq address CONTRACT_OWNER)
    (default-to false (get authorized (map-get? authorized-managers { manager-address: address })))
  )
)

;; Get employee wage calculation for current period
(define-read-only (get-pending-wages (employee-address principal))
  (match (map-get? employees { employee-address: employee-address })
    employee-data 
      (if (get active employee-data)
        (some (* (get hourly-rate employee-data) (get hours-worked employee-data)))
        none
      )
    none
  )
)