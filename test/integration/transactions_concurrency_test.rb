require "test_helper"

class TransactionsConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  def setup
    super
    suffix = SecureRandom.hex(4)
    @org = Organization.create!(name: "Lock Org #{suffix}")
    @maker = @org.users.create!(email: "maker-#{suffix}@example.com", password: "password123", role: "maker")
    @admin_a = @org.users.create!(email: "admin-a-#{suffix}@example.com", password: "password123", role: "admin")
    @admin_b = @org.users.create!(email: "admin-b-#{suffix}@example.com", password: "password123", role: "checker")
    @account = @org.accounts.create!(
      created_by: @maker,
      name: "Lock #{suffix}",
      account_type: "checking",
      opening_balance: 1000,
      currency: "INR",
      status: "APPROVED"
    )
    @account.transactions.create!(
      transaction_date: Date.current,
      transaction_type: "OPENING",
      category: "OTHER",
      description: "Opening balance",
      debit: 1000,
      credit: 0,
      balance: 1000,
      currency: "INR",
      reference_id: "OPENING-#{@account.id}",
      status: "ACTIVE",
      activated_at: Time.current
    )
  end

  def teardown
    if @account
      Task.where(taskable: @account.transactions).delete_all
      @account.transactions.delete_all
      @account.delete
    end
    [ @maker, @admin_a, @admin_b ].compact.each(&:delete)
    @org&.delete
    super
  end

  test "concurrent approvals produce a consistent activation-ordered chain" do
    first = create_pending_inflow(200, "C-FIRST")
    second = create_pending_inflow(300, "C-SECOND")
    first_task_id = first.tasks.first.id
    second_task_id = second.tasks.first.id

    errors = []
    threads = [
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          Task.find(second_task_id).approve!(by: @admin_a)
        rescue => e
          errors << e
        end
      end,
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          Task.find(first_task_id).approve!(by: @admin_b)
        rescue => e
          errors << e
        end
      end
    ]
    threads.each(&:join)

    assert_empty errors.map { |e| "#{e.class}: #{e.message}" }

    actives = @account.transactions.active.activation_ordered.to_a
    assert_equal 3, actives.size
    assert_equal BigDecimal("1500"), actives.last.balance

    previous = 0
    actives.each do |txn|
      expected = previous + txn.debit - txn.credit
      assert_equal expected, txn.balance, "broken chain at #{txn.reference_id}"
      previous = txn.balance
    end
  end

  private

  def create_pending_inflow(amount, reference_id)
    Transactions::Creator.new(
      account: @account,
      maker: @maker,
      attributes: {
        transaction_date: Date.current,
        transaction_type: "INFLOW",
        category: "OTHER",
        debit: amount,
        credit: 0,
        reference_id: reference_id
      }
    ).call
  end
end
