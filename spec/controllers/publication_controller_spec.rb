require 'rails_helper'

describe PublicationsController do
  describe 'GET map' do
    let(:publication_1) { create(:publication) }
    let(:publication_2) { create(:publication) }
    it 'shows the page' do
      get :map
      expect(response).to have_http_status(:success)
    end
  end

  describe 'GET list of publications' do
    let(:publication_1) { create(:publication) }
    let(:publication_2) { create(:publication) }
    it 'shows the page' do
      get :index
      expect(response).to have_http_status(:success)
    end
  end

  describe 'GET show/:id' do
    let(:publication_1) { create(:publication) }
    it 'shows the page' do
      get :show, params: { id: publication_1.id }
      expect(response).to have_http_status(:success)
    end
  end

  describe 'managing publications' do
    let(:address) { { country: 'AR', province: 'BA', locality: 'LP', address: 'Calle 7' } }
    let(:publication) { create(:publication) }

    # Saving with an address looks it up on the internet.
    before { allow_any_instance_of(Publication).to receive(:geocode) }

    context 'when signed out' do
      it('allows new') { get :new; expect(response).to have_http_status(:success) }

      it 'allows submitting, unapproved' do
        post :create, params: { publication: address.merge(name: 'Submitted') }
        expect(Publication.find_by!(name: 'Submitted')).not_to be_approved
      end

      it 'protects review' do
        get :review
        expect(response).to redirect_to(new_user_session_path)
      end

      it 'protects edit' do
        get :edit, params: { id: publication.id }
        expect(response).to redirect_to(new_user_session_path)
      end

      it 'protects update' do
        patch :update, params: { id: publication.id, publication: { name: 'Changed name' } }
        expect(response).to redirect_to(new_user_session_path)
        expect(publication.reload.name).not_to eq('Changed name')
      end

      it 'protects approve' do
        get :approve, params: { id: publication.id }
        expect(response).to redirect_to(new_user_session_path)
        expect(publication.reload).not_to be_approved
      end

      it 'protects revoke' do
        publication.update_columns(approved_at: 1.day.ago)
        get :revoke, params: { id: publication.id }
        expect(response).to redirect_to(new_user_session_path)
        expect(publication.reload).to be_approved
      end

      it 'protects destroy' do
        delete :destroy, params: { id: publication.id }
        expect(response).to redirect_to(new_user_session_path)
        expect(Publication.exists?(publication.id)).to be(true)
      end
    end

    context 'when signed in' do
      before { sign_in create(:user) }

      it 'approves' do
        get :approve, params: { id: publication.id }
        expect(publication.reload).to be_approved
      end

      it 'deletes' do
        delete :destroy, params: { id: publication.id }
        expect(Publication.exists?(publication.id)).to be(false)
      end
    end
  end
end
