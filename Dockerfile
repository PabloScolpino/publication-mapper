# The full Ruby image, not -slim or -alpine: it already has the compilers and libpq, so
# nothing is installed with apt. Debian 11 is the newest release with a Ruby 2.6 image,
# and its packages may leave the mirrors.
ARG RUBY_IMAGE=ruby:2.6-bullseye@sha256:a79c8ddb7f3d3748427e2d3a45dcae6d42f1d80d9ae3b98959b3a27b220bf434
ARG NODE_IMAGE=node:20-bullseye-slim@sha256:65ef49f7d24aefd012a7fc6f9a2b734bcc19e424976a81f60c86b47266ef5b28

FROM ${NODE_IMAGE} AS node

################################################################################
# Shared by every stage
#
FROM ${RUBY_IMAGE} AS base
WORKDIR /app
# Uglifier and CoffeeScript need a JavaScript runtime as soon as Rails boots.
COPY --from=node /usr/local/bin/node /usr/local/bin/node
# The version in Gemfile.lock.
RUN gem install bundler -v 1.17.2 --no-document
ENV BUNDLE_PATH=/bundler \
    BUNDLE_APP_CONFIG=/bundler/config
EXPOSE 3000
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]

################################################################################
# Production image
#
FROM base AS production
ENV RAILS_ENV=production \
    BUNDLE_DEPLOYMENT=1 \
    BUNDLE_WITHOUT=development:test \
    RAILS_LOG_TO_STDOUT=1 \
    RAILS_SERVE_STATIC_FILES=1

COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4 --retry 3 && rm -rf /bundler/ruby/*/cache

COPY . .
# Placeholders: compiling needs them set, and never connects to a database.
RUN SECRET_KEY_BASE=placeholder DATABASE_URL=postgres://placeholder/placeholder \
    bundle exec rake assets:precompile

# Only the directories that the app writes to belong to its user.
RUN useradd --uid 1000 --create-home rails && \
    mkdir -p tmp log && chown -R rails:rails tmp log
USER 1000:1000

################################################################################
# Development image, for docker-compose
#
FROM base AS development
ENV RAILS_ENV=development
COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4 --retry 3
