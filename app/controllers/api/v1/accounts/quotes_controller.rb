class Api::V1::Accounts::QuotesController < Api::V1::Accounts::BaseController
  before_action :check_authorization
  before_action :fetch_quote, only: [:show, :update, :destroy]

  def index
    @quotes = Current.account.quotes.order(created_at: :desc)
    @quotes = @quotes.where(status: params[:status]) if params[:status].present?
    @quotes = @quotes.where('name ILIKE :q OR email ILIKE :q OR reference ILIKE :q', q: "%#{params[:q].strip}%") if params[:q].present?
    render json: @quotes
  end

  def show
    render json: @quote
  end

  def create
    @quote = Current.account.quotes.create!(quote_params)
    render json: @quote, status: :created
  end

  def update
    @quote.update!(quote_params)
    render json: @quote
  end

  def destroy
    @quote.destroy!
    head :no_content
  end

  private

  def fetch_quote
    @quote = Current.account.quotes.find(params[:id])
  end

  def quote_params
    params.require(:quote).permit(
      :event, :webhook_id, :reference, :quote_id,
      :product_code, :product_name, :client_type,
      :name, :email, :phone,
      :premium_total, :premium_currency,
      :status, :ip_address, :submitted_at, :received_at
    )
  end
end
