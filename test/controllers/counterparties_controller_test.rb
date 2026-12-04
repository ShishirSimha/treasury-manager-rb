require "test_helper"

class CounterpartiesControllerTest < ActionDispatch::IntegrationTest
  test "create raises a CREATE task" do
    sign_in users(:maker)
    assert_difference("Task.where(action: 'CREATE').count") do
      post counterparties_path, params: {
        counterparty: {
          name: "New Vendor",
          kind: "supplier",
          bank_name: "HDFC Bank",
          account_number: "1010101010",
          ifsc: "hdfc0001234",
          currency: "inr"
        }
      }
    end

    counterparty = Counterparty.order(:id).last
    assert_equal "UNDER_REVIEW", counterparty.status
    assert_equal "HDFC0001234", counterparty.ifsc
    assert_equal "counterparty.create", AuditLog.order(:id).last.action
    assert_redirected_to counterparty_path(counterparty)
  end

  test "bank edit on an approved counterparty is staged" do
    sign_in users(:maker)
    counterparty = counterparties(:supplier)

    patch counterparty_path(counterparty), params: {
      counterparty: {
        name: counterparty.name,
        kind: counterparty.kind,
        bank_name: "ICICI Bank",
        account_number: "9999999999",
        ifsc: "ICIC0000001",
        currency: "INR"
      }
    }

    counterparty.reload
    assert_equal "HDFC0001234", counterparty.ifsc
    assert_equal "PENDING_BANK_CHANGE", counterparty.status
    assert_equal "ICIC0000001", counterparty.pending_bank_details["ifsc"]
    assert_redirected_to counterparty_path(counterparty)

    sign_in users(:checker)
    get counterparty_path(counterparty)
    assert_response :success
    assert_select "form[action=?]", approve_task_path(counterparty.tasks.pending.find_by!(action: "CHANGE_BANK"))

    sign_in users(:maker)
    get counterparty_path(counterparty)
    assert_select "form[action=?]", approve_task_path(counterparty.tasks.pending.find_by!(action: "CHANGE_BANK")), count: 0
  end
end
