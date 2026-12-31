# Data for the smoke tests on a throwaway database:
#   E2E_EMAIL=... E2E_PASSWORD=... bundle exec rails runner e2e/seed.rb
abort 'The database already has publications, not seeding it.' if Publication.exists?

ActiveRecord::Base.transaction do
  User.create!(email: ENV.fetch('E2E_EMAIL'), password: ENV.fetch('E2E_PASSWORD'))

  tag = Tag.create!(name: 'Smoke tag')
  # Points at an image that is already in the image store. Uploading one, or running the callback
  # that tells Cloudinary the file is in use, needs credentials.
  Attachinary::File.skip_callback(:create, :after, :remove_temporary_tag)
  Attachinary::File.create!(attachinariable: tag, scope: 'icon', public_id: 'logo',
                            version: '1', format: 'png', resource_type: 'image')

  publication = Publication.new(name: 'Smoke publication', description: 'Seeded for the smoke tests',
                                country: 'Argentina', province: 'Buenos Aires', locality: 'La Plata',
                                address: 'Calle 7', latitude: -34.92, longitude: -57.95,
                                approved_at: 1.day.ago, icon_tag: tag, tags: [tag])
  publication.save!(validate: false) # validating would look the address up on the internet
end
