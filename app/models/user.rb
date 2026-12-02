class User < ApplicationRecord
  validates :first_name, :last_name, :date_of_birth, presence: true

  validates :date_of_birth,
    comparison: { less_than_or_equal_to: -> { Date.current } },
    allow_nil: true
end
