require 'rails_helper'

RSpec.describe User, type: :model do
  subject(:user) do
    described_class.new(
      first_name: "John",
      last_name: "Doe",
      date_of_birth: Date.new(2000, 1, 1)
    )
  end

  describe "validations" do
    it "is valid with valid attributes" do
      expect(user).to be_valid
    end

    context "when first name is missing" do
      before do
        user.first_name = nil
      end

      it "is not valid" do
        expect(user).not_to be_valid
        expect(user.errors.of_kind?(:first_name, :blank)).to be true
      end
    end

    context "when last name is missing" do
      before do
        user.last_name = nil
      end

      it "is not valid" do
        expect(user).not_to be_valid
        expect(user.errors.of_kind?(:last_name, :blank)).to be true
      end
    end

    context "when date of birth is missing" do
      before do
        user.date_of_birth = nil
      end

      it "is not valid" do
        expect(user).not_to be_valid
        expect(user.errors.of_kind?(:date_of_birth, :blank)).to be true
      end
    end

    context "when date of birth is in the future" do
      before do
        user.date_of_birth = Date.tomorrow
      end

      it "is not valid" do
        expect(user).not_to be_valid
        expect(user.errors.of_kind?(:date_of_birth, :less_than_or_equal_to)).to be true
      end
    end
  end
end
