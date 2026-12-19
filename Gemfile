# frozen_string_literal: true

source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.0"

gem "pg"
gem "puma", "~> 7.2.0"

gem "jbuilder", "~> 2.7"

gem "dartsass-rails"
gem "importmap-rails"

gem "propshaft"
gem "bootstrap", "~> 5.3"
gem "font-awesome-sass", "~> 6.7"
gem "turbo-rails", "~> 2.0"
gem "stimulus-rails"

gem "simple_form"

gem "haml-rails", "~> 2.0"
gem "nokogiri"
gem "mini_portile2", "~> 2.8"
gem "rails-i18n"
gem "redcarpet"

gem "bcrypt", "~> 3.1.7"

gem "will_paginate"
gem "will_paginate-bootstrap5", require: "will_paginate-bootstrap4"

gem "rollbar"

gem "ruby-mp3info", require: false

gem "aws-sdk-s3"

gem "rack-attack"

gem "shrine", "~> 3.0"
gem "shrine-cloudinary", "~> 1.1"
gem "mime-types", "~> 3.7"
# Reads cover image dimensions for Shrine (store_dimensions), so uploads can be checked
gem "fastimage", "~> 2.4"

gem "device_detector", git: "https://github.com/stereosupersonic/device_detector"

gem "maxmind-geoip2", "~> 1.1"

gem "scenic", "~> 1.7" # for views in db

gem "redis", ">= 4.0.1"
gem "sidekiq", "~> 7.3"
gem "sidekiq-cron", "~> 2.4"
# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem "kamal", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false
gem "connection_pool", "~> 2.5.0" # there is an issue with MemCacheStore and connection_pool >= 3.0.0
group :development do
  # Schema comments in models, factories and specs (config in .annotaterb.yml)
  gem "annotaterb"
  gem "haml_lint"
  gem "listen", "~> 3.3"
  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false
  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false
  gem "rubocop-rails-omakase", require: false
  gem "rubocop-rspec", require: false
  gem "rubocop-capybara", require: false
end

group :development, :test do
  gem "pry-nav"
  gem "factory_bot_rails", "~> 6.4.2"
  gem "dotenv-rails"
  gem "foreman"
end

group :test do
  gem "rspec-rails"
  gem "capybara"
  gem "launchy" # for capybara save_and_open_page
  gem "webdrivers", require: false
  gem "selenium-webdriver", require: false

  gem "rexml", "~> 3.4"
  gem "compare-xml"
  gem "simplecov", require: false
  gem "super_diff", "~> 0.12.1"
end

gem "scout_apm", "~> 6.2"
