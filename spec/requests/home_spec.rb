# spec/requests/home_spec.rb
require 'rails_helper'

RSpec.describe 'Home', type: :request do
  let(:user) { create(:user) }

  describe 'GET /' do
    context 'when not logged in' do
      it 'redirects to login page' do
        get root_path
        expect(response).to redirect_to(login_path)
        follow_redirect!
        expect(response.body).to include('login-form')
      end
    end

    it 'renders home page for logged in user' do
      post login_path, params: { email: user.email, password: 'password123' }
      follow_redirect!

      get root_path
      expect(response.body).to include(user.email)
    end
  end
end
