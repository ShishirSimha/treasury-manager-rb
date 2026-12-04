require "test_helper"

class CounterpartyTest < ActiveSupport::TestCase
  setup do
    @counterparty = counterparties(:supplier)
    @original_ifsc = @counterparty.ifsc
  end

  test "CHANGE_BANK keeps the live IFSC until approve" do
    assert @counterparty.apply_edit!(
      by: users(:maker),
      profile: { "name" => @counterparty.name, "kind" => @counterparty.kind },
      bank: { "bank_name" => "ICICI Bank", "account_number" => "9999999999", "ifsc" => "icic0000001", "currency" => "INR" }
    )

    @counterparty.reload
    assert_equal @original_ifsc, @counterparty.ifsc
    assert_equal "PENDING_BANK_CHANGE", @counterparty.status
    assert_equal "ICIC0000001", @counterparty.pending_bank_details["ifsc"]

    task = @counterparty.tasks.pending.find_by!(action: "CHANGE_BANK")
    assert_difference("AuditLog.where(action: 'counterparty.change_bank_applied').count") do
      task.approve!(by: users(:checker))
    end

    @counterparty.reload
    assert_equal "ICIC0000001", @counterparty.ifsc
    assert_nil @counterparty.pending_bank_details
    assert_equal "APPROVED", @counterparty.status
  end

  test "reject CHANGE_BANK keeps the original details" do
    @counterparty.apply_edit!(
      by: users(:maker),
      profile: { "name" => "Renamed", "kind" => "supplier" },
      bank: { "bank_name" => "ICICI Bank", "account_number" => "9999999999", "ifsc" => "ICIC0000001", "currency" => "INR" }
    )
    task = @counterparty.tasks.pending.find_by!(action: "CHANGE_BANK")
    task.reject!(by: users(:checker), comment: "Wrong account")

    @counterparty.reload
    assert_equal "Renamed", @counterparty.name
    assert_equal @original_ifsc, @counterparty.ifsc
    assert_nil @counterparty.pending_bank_details
    assert_equal "APPROVED", @counterparty.status
  end

  test "a second bank edit replaces the staged details and does not open another task" do
    assert_difference -> { @counterparty.tasks.where(action: "CHANGE_BANK").count }, 1 do
      @counterparty.apply_edit!(
        by: users(:maker),
        profile: { "name" => @counterparty.name, "kind" => @counterparty.kind },
        bank: { "bank_name" => "ICICI Bank", "account_number" => "9999999999", "ifsc" => "ICIC0000001", "currency" => "INR" }
      )
      @counterparty.apply_edit!(
        by: users(:admin),
        profile: { "name" => @counterparty.name, "kind" => @counterparty.kind },
        bank: { "bank_name" => "Axis Bank", "account_number" => "8888888888", "ifsc" => "UTIB0000001", "currency" => "INR" }
      )
    end

    assert_equal "UTIB0000001", @counterparty.reload.pending_bank_details["ifsc"]
    assert_equal @original_ifsc, @counterparty.ifsc
  end
end
