require 'rails_helper'

RSpec.describe 'Health check', type: :request do
  it 'answers without signing in' do
    get '/up'

    expect(response).to have_http_status(:ok)
    expect(response.body).to eq('OK')
  end
end
