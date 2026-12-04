require "test_helper"

class PaymentsControllerTest < ActionDispatch::IntegrationTest
  test "create raises a PAY task and does not post to the ledger" do
    sign_in users(:maker)

    assert_no_difference("Transaction.count") do
      assert_difference("Task.where(action: 'PAY').count") do
        post payments_path, params: {
          payment: {
            account_id: accounts(:owners_checking).id,
            counterparty_id: counterparties(:supplier).id,
            amount: "40.00",
            payment_date: Date.current,
            reference: "NEW-1",
            description: "Vendor"
          }
        }
      end
    end

    payment = Payment.find_by!(reference: "NEW-1")
    assert_equal "PENDING", payment.status
    assert_equal "INR", payment.currency
    assert_redirected_to payment_path(payment)
    assert_equal "payment.create", AuditLog.order(:id).last.action
  end

  test "cannot pay an under-review counterparty" do
    sign_in users(:maker)
    post payments_path, params: {
      payment: {
        account_id: accounts(:owners_checking).id,
        counterparty_id: counterparties(:review_supplier).id,
        amount: "10.00",
        payment_date: Date.current,
        reference: "BLOCKED-1"
      }
    }

    assert_response :unprocessable_entity
    assert_match "must be approved", response.body
  end

  test "new payment lists only approved counterparties" do
    sign_in users(:maker)
    get new_payment_path

    assert_response :success
    assert_select "option", text: "Himalaya Hotels"
    assert_select "option", text: "Pending Supplier", count: 0
  end

  test "update ignores forged amount, date, account, and counterparty" do
    sign_in users(:maker)
    payment = payments(:hotel_payout)

    patch payment_path(payment), params: {
      payment: {
        description: "Updated note",
        amount: "1.00",
        payment_date: Date.current - 3,
        account_id: accounts(:owners_review).id,
        counterparty_id: counterparties(:review_supplier).id,
        status: "APPROVED",
        currency: "USD"
      }
    }

    payment.reload
    assert_equal "Updated note", payment.description
    assert_equal BigDecimal("125.5"), payment.amount
    assert_equal Date.current, payment.payment_date
    assert_equal accounts(:owners_checking), payment.account
    assert_equal counterparties(:supplier), payment.counterparty
    assert_equal "PENDING", payment.status
    assert_equal "INR", payment.currency
  end

  test "payment show offers approve only to a reviewer who is not the maker" do
    payment = payments(:hotel_payout)
    task = payment.tasks.create!(maker: users(:maker), action: "PAY")

    sign_in users(:checker)
    get payment_path(payment)
    assert_response :success
    assert_select "form[action=?]", approve_task_path(task)

    sign_in users(:maker)
    get payment_path(payment)
    assert_response :success
    assert_select "form[action=?]", approve_task_path(task), count: 0
    assert_match(/cannot approve your own task/, response.body)

    sign_in users(:auditor)
    get task_path(task)
    assert_response :success
    assert_select "form[action=?]", approve_task_path(task), count: 0
  end

  test "approved account offers new payment to a maker" do
    sign_in users(:maker)
    get account_path(accounts(:owners_checking))
    assert_select "a[href=?]", new_payment_path(account_id: accounts(:owners_checking).id)

    sign_in users(:auditor)
    get account_path(accounts(:owners_checking))
    assert_select "a[href=?]", new_payment_path(account_id: accounts(:owners_checking).id), count: 0
  end
end
