class Api::V1::Accounts::InsuranceCampaignsController < Api::V1::Accounts::BaseController
  before_action :fetch_campaign, only: [:show, :update, :destroy, :update_client]

  def index
    campaigns = InsuranceCampaign.where(account: Current.account).order(created_at: :desc)
    render json: campaigns.map { |c| campaign_summary(c) }
  end

  def show
    render json: campaign_detail(@campaign)
  end

  def create
    campaign = InsuranceCampaign.new(campaign_params.merge(account: Current.account, created_by_id: Current.user.id))
    campaign.search_criteria = params[:search_criteria].to_unsafe_h if params[:search_criteria]
    campaign.save!

    if params[:clients].present?
      params[:clients].each do |cl|
        campaign.insurance_campaign_clients.create!(
          client_name:    cl[:ClientName]    || cl[:client_name],
          policy_number:  cl[:PolicyNumber]  || cl[:policy_number],
          policy_type:    cl[:PolicyType]    || cl[:policy_type],
          expiry_date:    cl[:ExpiryDate]    || cl[:expiry_date],
          premium:        cl[:Premium]       || cl[:premium],
          contact_number: cl[:ContactNumber] || cl[:contact_number],
          business_type:  cl[:BusinessType]  || cl[:business_type],
          first_name:     cl[:FirstName]     || cl[:first_name],
          status:         'pending'
        )
      end
    end

    render json: campaign_detail(campaign), status: :created
  end

  def update
    @campaign.update!(campaign_params)
    render json: campaign_summary(@campaign)
  end

  def destroy
    @campaign.destroy!
    head :no_content
  end

  def search
    result = Insurance::ClientSearchService.new(search_params.to_h).call
    render json: result
  end

  def update_client
    client = @campaign.insurance_campaign_clients.find(params[:client_id])
    client.update!(status: params[:status]) if params[:status].present?
    client.update!(notes: params[:notes]) if params[:notes].present?
    render json: { id: client.id, status: client.status, notes: client.notes }
  end

  private

  def fetch_campaign
    @campaign = InsuranceCampaign.find_by!(id: params[:id], account: Current.account)
  end

  def campaign_params
    params.require(:campaign).permit(:name, :campaign_type, :status, :description, :start_date, :end_date, :budget)
  end

  def search_params
    params.permit(:policy_type, :expiry_from, :expiry_to, :min_premium, :max_premium,
                  :client_name, :phone_number, :days_to_expiry, :business_type)
  end

  def campaign_summary(c)
    {
      id:              c.id,
      name:            c.name,
      campaign_type:   c.campaign_type,
      status:          c.status,
      description:     c.description,
      start_date:      c.start_date,
      end_date:        c.end_date,
      budget:          c.budget,
      client_count:    c.client_count,
      conversion_rate: c.conversion_rate,
      created_at:      c.created_at,
      updated_at:      c.updated_at
    }
  end

  def campaign_detail(c)
    campaign_summary(c).merge(
      search_criteria: c.search_criteria,
      clients: c.insurance_campaign_clients.map do |cl|
        {
          id:             cl.id,
          client_name:    cl.client_name,
          policy_number:  cl.policy_number,
          policy_type:    cl.policy_type,
          expiry_date:    cl.expiry_date,
          premium:        cl.premium,
          contact_number: cl.contact_number,
          business_type:  cl.business_type,
          first_name:     cl.first_name,
          status:         cl.status,
          notes:          cl.notes,
          contacted_at:   cl.contacted_at
        }
      end
    )
  end
end
