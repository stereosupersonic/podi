# AGENTS.md

Guidance for coding agents (Claude Code, Codex, Cursor, …) working in this repository.

## What Podi Is

Podi is a self-hosted podcast publishing platform for **one podcast with one admin**, live at
https://www.wartenberger.de. It covers:

- Public episode pages, an episode list with endless scrolling, and live search
- The RSS feed for podcast directories (`/episodes.rss`)
- mp3 download tracking with device detection and geolocation
- An admin area (`/admin`) for episodes, settings, download events and statistics

## Tech Stack

| Layer | Technology |
|---|---|
| Audio storage | Active Storage (disk locally, S3 + CloudFront in production) |
| Image storage | Shrine + Cloudinary (`app/uploaders/image_uploader.rb`) |
| Auth | Session-based, `has_secure_password` on `User` (no Devise) |
| Rate limiting | Rack::Attack (`config/initializers/rack_attack.rb`); `POST /login` allows 10 attempts per IP in 3 minutes (`rate_limit` in `Users::SessionsController`) |

## Getting It Running

Requirements: Ruby from `.ruby-version`, PostgreSQL and Redis running locally.

```sh
bin/setup      # installs gems, prepares the database, then starts bin/dev
bin/dev        # foreman with Procfile.dev: web server, dartsass watcher, Sidekiq
```

`config/database.yml` connects to `DATABASE_HOST` (default `0.0.0.0`) as
`DATABASE_USERNAME`/`DATABASE_PASSWORD` (default `postgres`/`postgresdb`). Local configuration goes in
`.env`, loaded by dotenv.

## Running Specs and Checks

**Run only the specs relevant to your change locally.** The full suite runs in CI.

```sh
bin/rspec spec/models/episode_spec.rb          # one file
bin/rspec spec/requests/episodes_spec.rb:12    # one example
bin/rubocop                                     # style (rubocop-rails-omakase + project rules)
bin/brakeman --no-pager                         # security static analysis
bin/bundler-audit                               # vulnerable gems
git diff --unified=0 origin/master...HEAD | bin/coverage-check   # after the specs ran
```

`bin/ci` runs everything (setup, RuboCop, RSpec, bundler-audit, Brakeman) as defined in `config/ci.rb`.
`bin/docker-tests` runs the full suite in Docker exactly as GitHub Actions does
(`docker-compose.test.yml`, with Selenium in a `chrome` container). Use it for `js: true` system specs:
run locally, they fail when the installed Chrome is newer than any chromedriver `webdrivers` can find.

### Coverage

SimpleCov measures every spec run, in CI as well (`.simplecov`, lines only); the report is
`coverage/index.html`, or the folder `COVERAGE_DIR` names. On a pull request the `docker` job runs
the suite with `COVERAGE_DIR=tmp/coverage`, copies the report out of the container and runs
`bin/coverage-check`, which fails when a line of Ruby the pull request adds or changes under `app/`
or `lib/` never ran while the specs ran, and names each one. A line no spec can reach goes between
two `# :nocov:` markers, with a comment saying why. The job writes the totals and the result of the
check into the summary of the run and uploads the whole report as the artifact `coverage`.
SimpleCov measures Ruby only: views and Stimulus controllers are covered by system specs, not by
this check. Run only some specs locally and the check reports every changed line those specs did
not reach.

### Spec Layout

| Directory | What goes there |
|---|---|
| `spec/models/` | Validations, scopes, model methods |
| `spec/requests/` | Controller behaviour over HTTP: status codes, formats, redirects |
| `spec/system/` | Capybara flows. Default driver is `rack_test`; tag with `js: true` only when JavaScript is needed (Selenium, much slower) |
| `spec/system/admin/` | Admin flows. Log in with `login_as(create(:user, :admin))` from `spec/support/login_helpers.rb` |
| `spec/services/`, `spec/presenters/`, `spec/jobs/` | Unit specs for those layers |

- Factories are in `spec/factories/`. The `:episode` factory attaches `spec/fixtures/test-001.mp3` and
  analyzes it, so episodes have a real duration.
- Many episode pages need a `Setting` record: `create(:setting)`.
- Stub the GeoIP lookup in specs that trigger downloads:
  `allow(FetchGeoData).to receive(:call).and_return({})`.
- Custom matchers live in `spec/support/` (`html_matcher`, `xml_matcher`, `meta_matcher`, …).
- Unpermitted request parameters **raise in test** but are only logged in production
  (`action_on_unpermitted_parameters` in `config/environments/`). A spec sending an extra field fails with
  `ActionController::UnpermittedParameters` even though production would ignore it.

## Architecture and Conventions

### Where Code Goes

- **Controllers** (`app/controllers/`) stay thin. Admin controllers inherit from `Admin::BaseController`,
  which runs `authorize_admin`. Shared helpers (`current_user`, `current_setting`, `authenticate_user!`)
  live in `ApplicationController`.
- **Service objects** (`app/services/`) inherit from `BaseService`, which includes `ActiveModel::Model`
  and offers `ServiceName.call(args)` → `new(args).call`. Name them for the action they perform
  (`ConvertChapters`, `FetchGeoData`, `ParseVtt`).
- **Presenters** (`app/presenters/`) inherit from `ApplicationPresenter` (a `SimpleDelegator`). Use `o`
  for the wrapped object and `h` for view helpers, and wrap collections with `EpisodePresenter.wrap(records)`.
  View formatting belongs here, never in models or controller helpers.
- **Jobs** (`app/jobs/`) run on Sidekiq through Active Job. Recurring jobs are listed in
  `config/schedule.yml`, which sidekiq-cron loads when Sidekiq starts; `/sidekiq` shows them under "Cron".
- **Statistics** come from PostgreSQL views managed by Scenic (`db/views/`), read through the read-only
  models `EpisodeStatistic` and `EpisodeCurrentStatistic`. All time windows (`a12h`, `a1d`, `a7d`, …)
  are computed in the view SQL, so a new window means a new view version. Change a view with a new
  versioned SQL file and `update_view`, never by editing an existing version.
- **Uploads use two stacks:** episode images go through Shrine + Cloudinary (`image_data` column,
  `ImageUploader`), audio through Active Storage + S3. Follow the stack of the file type you are touching.
- **Live search and endless scrolling** are Stimulus controllers in `app/javascript/controllers/`.
  `search` submits the navbar form (debounced) into the Turbo Frame `search_results` in the layout,
  which `episodes#search` renders; `infinite-scroll` loads the next `episodes/_page` when its sentinel
  scrolls into view.
- `WelcomeController#epsiode` (sic) serves the numeric shortcut route `/:id` (e.g. `/006`). The
  misspelling is part of the routing; don't rename it in passing.

### Episode Visibility

The publication state of an `Episode` is defined by these columns:

| Field | Meaning |
|---|---|
| `active` | Released: listed on the homepage, in the episode list, search, the RSS feed and the sitemap |
| `visible` | Reachable by direct link (`/episodes/:slug`, `/:number`). `visible: true, active: false` is how previews are shared |
| `published_on` | Release date; episodes dated in the future are not listed yet |
| `rss_feed` | Default `true`. Only filters the RSS feed, on top of `active`: `rss_feed: false` keeps a released episode on the website but out of podcast apps (Spotify, Apple). No effect on unreleased episodes |

`active` defaults to `false`: every new episode, from the admin or the API, is a draft until someone
ticks "Active". The admin index marks drafts with a "Draft" badge.

`Episode.published` (`visible AND active AND published_on <= today`) is the public listing.
`episodes#show` only requires `visible`.

Other `Episode` details:

- `slug` is built by `Episode#build_slug` from the zero-padded number and the title
  (`"001 Title".parameterize(locale: :de)`), and new episodes are created through `EpisodeCreator`,
  which also assigns `Episode.next_number`. `number`, `slug` and `title` are unique.
- Permitted attributes are listed in `Episode::ATTRIBUTES`; the admin controller permits exactly those.
- Audio is required (`has_one_attached :audio`). Duration and size come from the blob metadata
  (`config/initializers/active_storage_analyzers.rb`).
- `tags` is a PostgreSQL text array, edited as a comma-separated `tag_list`.
- `description` and `nodes` are Markdown, rendered with `render_markdown`, which sanitizes the HTML
  (API tokens can write them). Never mark rendered Markdown `html_safe` directly.
- Covers are uploaded through `image` (Shrine) and must be square, 1400–3000 px (Apple, Spotify);
  `ImageUploader` rejects anything else. The `artwork_url` column only serves episodes 001–019 from
  before the uploads and is no longer editable.
- The RSS description of an episode (description, chapters, show notes and the contact block from the
  settings) may be at most 4000 bytes. When the show notes would push it over, `EpisodeFeedPresenter`
  replaces them with a link to the episode page. `FeedDescriptionSizeValidator` checks the result on
  save, so only description and chapters can still be too long, and episode specs need a `Setting` record.

### External API

`/api/v1` (`app/controllers/api/v1/`) inherits from `ActionController::API` and authenticates with
`ApiToken` (`Authorization: Bearer`, only the SHA-256 digest is stored, tokens only work for admins).
Episodes created through it are always `active: false, visible: true` drafts: the API controller sets
this, `EpisodeCreator` (shared with the admin) doesn't know about it. Responses are rendered with
jbuilder (`app/views/api/v1/`). Rate limits (60 requests a minute per token, 10 failed
authentications a minute per IP) live in `Api::V1::BaseController` and count in `Rails.cache`, not in
Rack::Attack, because they depend on the authentication result. Endpoints: `GET ping`,
`GET episodes`, `GET episodes/:id`, `POST episodes`, `PATCH episodes/:id`, `GET tags`. `PATCH` permits the
same fields as `POST` (`PERMITTED_ATTRIBUTES`), so the API can never publish. Documentation: `docs/api.md`.

### YouTube Views

`Episode#youtube_url` links the episode's video; `YoutubeUrl` reads the video id from it, and the model
rejects a URL without one. `YoutubeViewsJob` asks `FetchYoutubeViews` (YouTube Data API v3, 50 videos per
request, `YOUTUBE_API_KEY`) for the views and stores them with `update_columns` in `youtube_views` and
`youtube_views_fetched_at`, so an episode that fails a validation still gets its numbers. It runs daily
at 05:00 Berlin time from `config/schedule.yml` and from the "Fetch all YouTube views" button
(`Admin::YoutubeViewsController`). Specs stub `FetchYoutubeViews` or `Net::HTTP`, never call YouTube.

### Download Tracking

`EpisodesController#show` with format `mp3` deduplicates per IP for 2 minutes through `Rails.cache`. It
then publishes the `track_mp3_downloads` notification and redirects to the CDN URL.
`config/initializers/register_events.rb` subscribes and enqueues `Mp3EventJob`, which parses the user
agent, creates an `Event` and enqueues `GeoDataJob`. Logged-in users and `?notracking=1` are not
tracked. `BotDetector` decides what is a bot: DeviceDetector's `bot?`, plus `BOT_USER_AGENTS` for the
ones it misses. Bots are stored with `client_bot: true` but don't increase `downloads_count`. The
statistics views still count every event.

### Settings

`Setting.current` is the singleton podcast configuration (title, author, iTunes category, social URLs,
default artwork). It raises if no record exists.

## Code Style

- **HAML** for all templates, never ERB.
- Models, factories and model specs start with a generated `# == Schema Information` header
  (annotaterb, configured in `.annotaterb.yml`). It regenerates on `bin/rails db:migrate` in development;
  otherwise run `bundle exec annotaterb models`. Never edit it by hand.
- Strong params use `params.require(:model).permit(...)`, matching the existing controllers.
- Admin forms use SimpleForm (`= f.input :field`).
- I18n keys use the full path (`t("episodes.search.placeholder")`), never lazy lookup. Locales are in
  `config/locales/` (`de`, `en`).
- Read configuration from `ENV` in `config/` and initializers. New environment variables go into the
  README and, if they are needed in production, into `config/deploy.yml`.
- Match the style of the surrounding code, and keep comments to the *why*.

## Workflow

- **Branch first.** Never commit to `master`; create a feature branch before touching any file.
- **TDD.** Write a failing spec, see it fail, write the minimal code to pass it, then refactor.
- **Commits** are atomic, use conventional prefixes and the imperative mood: `feat: add episode tags`,
  `fix: …`, `refactor: …`, `test: …`, `docs: …`. Keep the summary under 50 characters.
- **Pull requests** target `master` on GitHub (`stereosupersonic/podi`). CI (`.github/workflows/ci.yml`)
  runs Brakeman, bundler-audit, RuboCop and the full RSpec suite in Docker, and on a pull request checks
  that every changed line of Ruby ran in the specs (see [Coverage](#coverage)).
- **Implementation plans** live in `docs/plans/` while they are being implemented. Remove a plan once
  its PR is merged: the code, the PR description and git history are the record from then on.

## Deployment

A merge to `master` triggers `.github/workflows/deploy.yml` once CI has passed. It deploys with Kamal
(`config/deploy.yml`) to the production VPS: a `web` role behind kamal-proxy with SSL, a `job` role
running `bin/jobs`, and Postgres and Redis as accessories. Secrets come from `.kamal/secrets`.

Useful Kamal aliases: `bin/kamal console`, `bin/kamal logs`, `bin/kamal shell`, `bin/kamal dbc`.

## Backups

The database is backed up nightly in two stages, both Kamal accessories in `config/deploy.yml` (times in UTC):

| Time | Accessory | What it does |
|---|---|---|
| 02:00 | `postgres_backup` (`kartoza/pg-backup:17-3.5`) | `pg_dump` of `podi_production` into `/home/stereosonic/backups/podi` on the host, kept 30 days |
| 04:00 | `backup_offsite` (`rclone/rclone`, `crond` runs `config/backup/upload.sh` from `config/backup/crontab`) | uploads the newest dump unencrypted to `s3://podi-backup` (eu-west-1), then pings uptime-kuma |

- Only `podi_production` is dumped. Cache and queue databases are rebuilt by the app. Audio and images
  live in S3 through Active Storage and are not part of this backup
- The dump goes to `daily/`, on Sundays also to `weekly/`, on the 1st also to `monthly/`. The bucket's
  lifecycle rules delete `daily/` after 7 days, `weekly/` after 35 and `monthly/` after 365, and older
  versions after 30
- The IAM user behind the backup key may only list, read and write this bucket, never delete, so a
  compromised host cannot remove a backup. The backups are unencrypted: anyone with that key or access to
  the AWS account can read them
- The uptime-kuma push monitor "Backup podi" alerts when no ping arrives within 25 hours: a failed upload,
  a stopped container or a lost host. The script pings only when the upload worked
- Dump file names carry the container's UTC time: `2026-12-03_02:00:01.podi_production.dmp`

### Secrets

In `.kamal/secrets`, and as GitHub repository secrets for the deploy workflow:

| Secret | Purpose |
|---|---|
| `POSTGRES_PASS` | pg_dump password, same value as `POSTGRES_PASSWORD` |
| `BACKUP_AWS_ACCESS_KEY_ID`, `BACKUP_AWS_SECRET_ACCESS_KEY` | IAM user `podi-backup`: list, get and put on the bucket `podi-backup` only |
| `KUMA_PUSH_URL` | push URL of the uptime-kuma monitor |

### Changing the accessories

`bin/kamal deploy` never touches accessories. A change to either block takes effect only through
`bin/kamal accessory reboot <name>` (or `boot` for a new one). `reboot` stops and removes the container
before it boots the new one, and does not roll back when booting fails: check
`docker ps -a | grep backup` on the host afterwards.

`/home/stereosonic/backups` must belong to `stereosonic`, or Kamal cannot create the `podi` folder in it
(`mkdir: Permission denied`). Docker creates a missing bind-mount folder as root. busybox `crond` ignores
a crontab that root doesn't own, and Kamal uploads files as `stereosonic`, so the container installs the
crontab with `crontab` at start.

### Running a backup now

```bash
ssh podi 'docker exec podi-postgres_backup /backup-scripts/backups.sh'   # fresh dump
ssh podi 'docker exec podi-backup_offsite sh /backup/upload.sh'          # upload it, ping uptime-kuma
ssh podi 'docker exec podi-backup_offsite rclone lsf s3:podi-backup/daily/'
ssh podi 'docker logs podi-backup_offsite'
```

### Restoring

`bin/dbdownload [file]` fetches the newest dump from S3 into `latest.dump` (or `file`), without access to
the host. It reads the bucket and the credentials from `config/deploy.yml` and `.kamal/secrets` and runs
rclone through Docker, in the image the server uses. Older dumps can be downloaded in the AWS console.
`bin/dbsync` calls it and imports `latest.dump` into `podi_development` (creating it if needed); that needs
a local `pg_restore` of version 17 or newer, as the dumps come from Postgres 17 (`brew install libpq`, with
`/opt/homebrew/opt/libpq/bin` early in `PATH`). `bin/dbsync --server` dumps the live production database
over SSH instead.

Restore it into a throwaway Postgres first and check it. Use `--mount`, not `-v`: the colons in the
dump name break `-v`.

```bash
docker run -d --rm --name podi-restore -e POSTGRES_HOST_AUTH_METHOD=trust \
  --mount type=bind,source="$PWD/latest.dump",target=/restore.dmp,readonly postgres:17
docker exec podi-restore createdb -U postgres podi_restore
docker exec podi-restore pg_restore -U postgres -d podi_restore --no-owner /restore.dmp
docker exec podi-restore psql -U postgres -d podi_restore -c "select count(*) from episodes"
docker stop podi-restore
```

Restoring into production overwrites the live data: restore into a new database, check it, then point
the app at it. Never `pg_restore --clean` into `podi_production` in passing.
