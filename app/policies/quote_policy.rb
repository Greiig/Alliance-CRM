class QuotePolicy < ApplicationPolicy
  def index?
    @account_user.administrator? || @account_user.supervisor? || @account_user.agent?
  end

  def show?
    index?
  end

  def create?
    @account_user.administrator? || @account_user.supervisor?
  end

  def update?
    @account_user.administrator? || @account_user.supervisor?
  end

  def destroy?
    @account_user.administrator?
  end
end
