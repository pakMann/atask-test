require 'rails_helper'

RSpec.describe 'Sessions', type: :request do
  let(:user) { create(:user, password: '123123123', password_confirmation: '123123123') }

  describe 'GET /login' do
    it 'renders login form' do
      get login_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include('Login')
    end
  end

  describe 'POST /login' do
    it 'logs in with valid credentials' do
      post login_path, params: { email: user.email, password: '123123123' }
      expect(session[:user_id]).to eq(user.id)
      expect(response).to redirect_to(root_path)
      follow_redirect!
      expect(response.body).to include(user.email)
    end

    it 'fails with invalid credentials' do
      post login_path, params: { email: user.email, password: 'wrong' }
      expect(session[:user_id]).to be_nil
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include('Invalid email or password')
    end
  end

  describe 'DELETE /logout' do
    it 'logs out user' do
      post login_path, params: { email: user.email, password: '123123123' }
      expect(session[:user_id]).to eq(user.id)

      # logout
      delete logout_path
      expect(session[:user_id]).to be_nil
      expect(response).to redirect_to(login_path)
      follow_redirect!
      expect(response.body).to include('Logged out successfully')
    end
  end
end
