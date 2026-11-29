# frozen_string_literal: true

RSpec.describe Onetime::Models::Customer do
  let(:email) { "role-#{SecureRandom.hex(4)}@example.com" }

  it "rejects an arbitrary role at creation" do
    expect do
      described_class.create(email: email, password_hash: "hash", role: "superuser")
    end.to raise_error(Onetime::ValidationError)
  end

  it "rejects an arbitrary role on update and leaves the record unchanged" do
    customer = described_class.create(email: email, password_hash: "hash")

    expect { described_class.update_role(customer[:id], "superuser") }
      .to raise_error(Onetime::ValidationError)
    expect(described_class.find(customer[:id])[:role]).to eq("customer")
  end
end
