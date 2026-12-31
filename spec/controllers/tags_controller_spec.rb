require 'rails_helper'

describe TagsController do
  let(:tag) { create(:tag) }

  context 'when signed in' do
    before { sign_in create(:user) }

    it 'shows the list' do
      get :index
      expect(response).to have_http_status(:success)
    end

    it 'shows a tag' do
      get :show, params: { id: tag.id }
      expect(response).to have_http_status(:success)
    end
  end

  context 'when signed out' do
    after { expect(response).to redirect_to(new_user_session_path) }

    it('protects index') { get :index }
    it('protects show') { get :show, params: { id: tag.id } }
    it('protects new') { get :new }
    it('protects edit') { get :edit, params: { id: tag.id } }

    it 'protects create' do
      expect { post :create, params: { tag: { name: 'Nope' } } }.not_to change(Tag, :count)
    end

    it 'protects update' do
      patch :update, params: { id: tag.id, tag: { name: 'Changed' } }
      expect(tag.reload.name).not_to eq('Changed')
    end

    it 'protects destroy' do
      delete :destroy, params: { id: tag.id }
      expect(Tag.exists?(tag.id)).to be(true)
    end
  end
end
