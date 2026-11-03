require 'rails_helper'

RSpec.describe Tenant, type: :model do
  subject { build(:tenant) }

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_uniqueness_of(:name) }
    it { is_expected.to validate_presence_of(:slug) }
    it { is_expected.to validate_uniqueness_of(:slug) }
  end

  describe "associations" do
    it { is_expected.to have_many(:users).dependent(:destroy) }
    it { is_expected.to have_many(:projects).dependent(:destroy) }
    it { is_expected.to have_many(:accounts).dependent(:destroy) }
  end

  describe "#generate_api_key" do
    it "generates a unique api key before create" do
      tenant = create(:tenant)
      expect(tenant.api_key).to be_present
      expect(tenant.api_key.length).to eq(64)
    end
  end

  describe "#reset_api_key!" do
    it "generates a new api key" do
      tenant = create(:tenant)
      old_key = tenant.api_key
      tenant.reset_api_key!
      expect(tenant.api_key).not_to eq(old_key)
    end
  end

  describe "#within_user_limit?" do
    it "returns true when under limit" do
      tenant = create(:tenant)
      create_list(:user, 5, tenant: tenant)
      expect(tenant.within_user_limit?).to be true
    end
  end
end
